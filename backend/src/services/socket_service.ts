
import type { Server } from "socket.io";

export type IProductChangeType =
  | "created"
  | "updated"
  | "deleted"
  | "reordered";

export interface IOrderSocketUpdate {
  orderId: string;
  userId: string;
  status: "placed" | "shipped" | "delivered" | "cancelled";
}

export class SocketService {
  private static io: Server | null = null;

  public static setServer(data: {
    io: Server;
  }): void {
    SocketService.io = data.io;
  }

  public static emitCatalogueUpdated(data: {
    productId?: string;
    changeType: IProductChangeType;
    stockVersion?: number;
  }): void {
    if (!SocketService.io) {
      console.log("Socket.IO server is not initialized");
      return;
    }

    SocketService.io.emit("catalogue_updated", {
      productId: data.productId,
      changeType: data.changeType,
      stockVersion: data.stockVersion
    });
  }

  public static emitOrderUpdated(data: IOrderSocketUpdate): void {
    if (!SocketService.io) {
      console.log("Socket.IO server is not initialized");
      return;
    }

    const orderUpdate = {
      orderId: data.orderId,
      status: data.status
    };

    SocketService.io.to("admin").emit(
      "order_updated",
      orderUpdate
    );

    SocketService.io.to("user:" + data.userId).emit(
      "order_updated",
      orderUpdate
    );
  }
}
