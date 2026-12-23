import "dotenv/config";
import { createServer } from "node:http";
import { Server } from "socket.io";
import jwt from "jsonwebtoken";

import { Database } from "./config/database.js";
import { SeedService } from "./services/seed_service.js";
import {
  SocketAuthService,
  ISocketUserSession,
} from "./services/socket_auth_service.js";
import app from "./app.js";
import { SocketService } from "./services/socket_service.js";

async function ioStartServer(): Promise<void> {
  try {
    const jwtSecret = process.env.JWT_SECRET;

    if (!jwtSecret || jwtSecret.length < 32) {
      throw new Error("JWT_SECRET must contain at least 32 characters");
    }

    await Database.connect();

    if (process.env.SKIP_INITIAL_SEED !== "true") {
      await SeedService.seedInitialData();
    }


    const port: number = Number(process.env.PORT) || 5000;

    const httpServer = createServer(app);

    const io = new Server(httpServer, {
      cors: {
        origin: "*",
        methods: ["GET", "POST"],
      },
    });

    SocketService.setServer({
      io: io,
    });

    io.use(function (socket, next): void {
      const token = socket.handshake.auth?.token;

      if (typeof token !== "string") {
        next(new Error("Authentication token is required"));
        return;
      }

      SocketAuthService.authenticateSocket({
        token: token,
      })
        .then(function (authUser: ISocketUserSession): void {
          socket.data.authUser = authUser;
          next();
        })
        .catch(function (error: unknown): void {
          console.log("Socket authentication failed:", error);
          next(new Error("Unauthorized"));
        });
    });

    io.on("connection", function (socket): void {
      const authUser = socket.data.authUser as ISocketUserSession;
      const token = socket.handshake.auth?.token as string;
      const tokenPayload = jwt.decode(token);

      if (
        typeof tokenPayload !== "object" ||
        tokenPayload === null ||
        typeof tokenPayload.exp !== "number"
      ) {
        socket.disconnect(true);
        return;
      }

      const remainingLifetime = tokenPayload.exp * 1000 - Date.now();

      if (remainingLifetime <= 0) {
        socket.disconnect(true);
        return;
      }

      const expiryTimer = setTimeout(function (): void {
        console.log(`Socket authentication expired: ${socket.id}`);
        socket.disconnect(true);
      }, remainingLifetime);

      socket.join(`user:${authUser.userId}`);

      if (authUser.isAdmin) {
        socket.join("admin");
      }

      console.log(`Authenticated socket connected: ${socket.id}`);

      socket.on("disconnect", function (): void {
        clearTimeout(expiryTimer);
        console.log(`Socket disconnected: ${socket.id}`);
      });
    });

    httpServer.listen(port, function (): void {
      console.log(`Shopping Mart API running on port ${port}`);
      console.log("Socket.IO server is ready");
    });
  } catch (error: unknown) {
    console.error("Failed to start Shopping Mart API:", error);
    process.exitCode = 1;
  }
}

ioStartServer();
