
import type { Request, Response } from "express";
import { OrderService } from "../services/order_service.js";
import { UserModel } from "../models/user_model.js";
import type { IAuthTokenPayload } from "../middleware/auth_middleware.js";
import { SocketService } from "../services/socket_service.js";

export class OrderController {
  public static async ioPlaceOrder(req: Request, res: Response): Promise<void> {
    const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

    if (!authUser) {
      res.status(401).json({
        success: false,
        message: "Authentication is required"
      });
      return;
    }

    try {
      const orderInput = req.body.order || req.body;
      const orderData = {
        ...orderInput,
        userId: authUser.userId
      };

      const order = await OrderService.placeOrder({
        order: orderData
      });
      SocketService.emitOrderUpdated({
        orderId: order.orderId,
        userId: order.userId,
        status: order.status
      });
      res.status(201).json({
        success: true,
        message: "Order placed successfully",
        data: order
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to place order";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioGetOrderById(req: Request, res: Response): Promise<void> {
    const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

    if (!authUser) {
      res.status(401).json({
        success: false,
        message: "Authentication is required"
      });
      return;
    }

    try {
      const orderId = req.body.orderQuery?.orderId || req.body.orderId || req.params.orderId;

      if (!orderId) {
        res.status(400).json({
          success: false,
          message: "Order ID is required"
        });
        return;
      }

      const order = await OrderService.getOrderById({
        orderId: orderId
      });

      if (!order) {
        res.status(404).json({
          success: false,
          message: "Order not found"
        });
        return;
      }

      if (order.userId !== authUser.userId) {
        if (!authUser.roleArray.includes("admin")) {
          res.status(403).json({
            success: false,
            message: "You are not authorized to view this order"
          });
          return;
        }

        const currentUser = await UserModel.getUserByMobileNumber({
          mobileNumber: authUser.mobileNumber
        });

        if (
          !currentUser ||
          currentUser.userId !== authUser.userId ||
          !currentUser.roleArray.includes("admin")
        ) {
          res.status(403).json({
            success: false,
            message: "You are not authorized to view this order"
          });
          return;
        }
      }

      res.status(200).json({
        success: true,
        data: order
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to retrieve order";

      res.status(500).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioGetUserOrderArray(req: Request, res: Response): Promise<void> {
    const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

    if (!authUser) {
      res.status(401).json({
        success: false,
        message: "Authentication is required"
      });
      return;
    }

    try {
      const orderArray = await OrderService.getOrderArrayByUserId({
        userId: authUser.userId
      });

      res.status(200).json({
        success: true,
        data: orderArray
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to retrieve user orders";

      res.status(500).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioGetAllOrderArray(req: Request, res: Response): Promise<void> {
    try {
      const orderArray = await OrderService.getAllOrderArray();

      res.status(200).json({
        success: true,
        data: orderArray
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to retrieve all orders";

      res.status(500).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioUpdateOrderStatus(req: Request, res: Response): Promise<void> {
    try {
      const orderUpdate = req.body.orderUpdate || req.body;
      const order = await OrderService.updateOrderStatus({
        orderUpdate: orderUpdate
      });

      if (!order) {
        res.status(404).json({
          success: false,
          message: "Order not found"
        });
        return;
      }
      SocketService.emitOrderUpdated({
        orderId: order.orderId,
        userId: order.userId,
        status: order.status
      });
      res.status(200).json({
        success: true,
        message: "Order status updated to " + order.status,
        data: order
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to update order status";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioCancelOrder(req: Request, res: Response): Promise<void> {
    const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

    if (!authUser) {
      res.status(401).json({
        success: false,
        message: "Authentication is required"
      });
      return;
    }

    try {
      const cancelInput = req.body.cancelOrder || req.body;
      const orderId = cancelInput.orderId;

      if (!orderId) {
        res.status(400).json({
          success: false,
          message: "Order ID is required"
        });
        return;
      }

      const order = await OrderService.cancelOrder({
        cancelOrder: {
          orderId: orderId,
          userId: authUser.userId
        }
      });
      SocketService.emitOrderUpdated({
        orderId: order.orderId,
        userId: order.userId,
        status: order.status
      });
      res.status(200).json({
        success: true,
        message: "Order cancelled successfully",
        data: order
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to cancel order";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }
}
