import {
  OrderModel,
  type IOrder,
  type IOrderItem,
  type IDeliveryAddress,
} from "../models/order_model.js";
import { ProductModel } from "../models/product_model.js";
import { CartModel } from "../models/cart_model.js";
import { randomUUID } from "node:crypto";
import { SocketService } from "./socket_service.js";


interface IStockUpdate {
  productId: string;
  size: string;
  quantity: number;
  operationId?: string;
}

export class OrderService {
  private static emitStockUpdates(
    itemArray: IOrderItem[],
  ): void {
    const notifiedProductIdArray: string[] = [];

    for (const item of itemArray) {
      if (notifiedProductIdArray.includes(item.productId)) {
        continue;
      }

      notifiedProductIdArray.push(item.productId);

      SocketService.emitCatalogueUpdated({
        productId: item.productId,
        changeType: "updated"
      });
    }
  }
  private static async restoreStockArray(
    stockUpdateArray: IStockUpdate[],
  ): Promise<boolean> {
    let restorationFailed = false;

    for (const stockUpdate of stockUpdateArray) {
      try {
        const operationId = stockUpdate.operationId || randomUUID();

        const restoredProduct = await ProductModel.incrementStockAtomic({
          productId: stockUpdate.productId,
          size: stockUpdate.size,
          quantity: stockUpdate.quantity,
          operationId: operationId,
        });

        if (!restoredProduct) {
          restorationFailed = true;

          console.error(
            "Stock restoration failed for product:",
            stockUpdate.productId,
            "size:",
            stockUpdate.size,
          );
        }
      } catch (error: unknown) {
        restorationFailed = true;

        console.error(
          "Stock restoration error for product:",
          stockUpdate.productId,
          error,
        );
      }
    }

    return !restorationFailed;
  }

  private static async restoreOrderStock(order: IOrder): Promise<void> {
    const stockUpdateArray: IStockUpdate[] = [];

    for (let itemIndex = 0; itemIndex < order.itemArray.length; itemIndex++) {
      const item = order.itemArray[itemIndex];

      stockUpdateArray.push({
        productId: item.productId,
        size: item.size,
        quantity: item.quantity,
        operationId: order.orderId + "_item_" + itemIndex,
      });
    }

    const restored = await OrderService.restoreStockArray(stockUpdateArray);

    if (!restored) {
      OrderService.emitStockUpdates(order.itemArray);

      throw new Error(
        "Order cancellation stock restoration is incomplete. Please retry or investigate.",
      );
    }

    OrderService.emitStockUpdates(order.itemArray);
  }
  private static async cancelOrderWithStockRestoration(
    orderId: string,
  ): Promise<IOrder> {
    const currentOrder = await OrderModel.getOrderById({
      orderId: orderId,
    });

    if (!currentOrder) {
      throw new Error("Order not found");
    }

    if (currentOrder.status === "cancelled") {
      return currentOrder;
    }

    if (currentOrder.status !== "placed") {
      throw new Error("Only placed orders can be cancelled");
    }

    const pendingOrder = await OrderModel.startStockRestoration({
      orderId: orderId,
    });

    if (!pendingOrder) {
      const latestOrder = await OrderModel.getOrderById({
        orderId: orderId,
      });

      if (latestOrder && latestOrder.status === "cancelled") {
        return latestOrder;
      }

      throw new Error(
        "Unable to start stock restoration. Please refresh and retry.",
      );
    }

    await OrderService.restoreOrderStock(pendingOrder);

    const cancelledOrder = await OrderModel.completeStockRestoration({
      orderId: orderId,
    });

    if (cancelledOrder) {
      return cancelledOrder;
    }

    const latestOrder = await OrderModel.getOrderById({
      orderId: orderId,
    });

    if (latestOrder && latestOrder.status === "cancelled") {
      return latestOrder;
    }

    throw new Error(
      "Stock was restored, but order cancellation could not be completed. Please retry.",
    );
  }
  public static async placeOrder(orderData: {
    order: {
      userId: string;
      customerName: string;
      customerPhone: string;
      deliveryAddress: IDeliveryAddress;
      itemArray?: IOrderItem[];
    };
  }): Promise<IOrder> {
    const input = orderData.order;

    if (!input.userId || !input.userId.trim()) {
      throw new Error("User ID is required to place order");
    }

    if (!input.customerName || !input.customerName.trim()) {
      throw new Error("Customer name is required");
    }

    if (!input.customerPhone || !input.customerPhone.trim()) {
      throw new Error("Customer phone number is required");
    }

    const userId = input.userId.trim();
    const customerName = input.customerName.trim();
    const customerPhone = input.customerPhone.trim();
    const address = input.deliveryAddress;

    if (
      !address ||
      !address.street ||
      !address.street.trim() ||
      !address.city ||
      !address.city.trim() ||
      !address.pinCode ||
      !address.pinCode.trim()
    ) {
      throw new Error(
        "Complete delivery address (street, city, pin code) is required",
      );
    }

    const requestedOrderItemArray: IOrderItem[] = [];

    if (input.itemArray && input.itemArray.length > 0) {
      for (const item of input.itemArray) {
        requestedOrderItemArray.push(item);
      }
    }

    if (requestedOrderItemArray.length === 0) {
      const cart = await CartModel.getCartByUserId({
        userId: userId,
      });

      if (!cart || cart.itemArray.length === 0) {
        throw new Error(
          "Your cart is empty. Please add items before placing order",
        );
      }

      for (const cartItem of cart.itemArray) {
        requestedOrderItemArray.push({
          productId: cartItem.productId,
          productName: "",
          category: "dress",
          price: 0,
          picture: "",
          size: cartItem.size,
          quantity: cartItem.quantity,
        });
      }
    }

    const mergedOrderItemArray: IOrderItem[] = [];

    for (const requestedItem of requestedOrderItemArray) {
      if (
        !requestedItem.productId ||
        typeof requestedItem.productId !== "string" ||
        !requestedItem.productId.trim()
      ) {
        throw new Error("Every order item must have a valid product ID");
      }

      if (
        !requestedItem.size ||
        typeof requestedItem.size !== "string" ||
        !requestedItem.size.trim()
      ) {
        throw new Error("Every order item must have a valid size");
      }

      if (
        !Number.isInteger(requestedItem.quantity) ||
        requestedItem.quantity < 1
      ) {
        throw new Error("Item quantity must be a positive whole number");
      }

      const productId = requestedItem.productId.trim();
      const size = requestedItem.size.trim();

      const existingIndex = mergedOrderItemArray.findIndex(function (item) {
        return item.productId === productId && item.size === size;
      });

      if (existingIndex >= 0) {
        mergedOrderItemArray[existingIndex].quantity += requestedItem.quantity;
      }

      if (existingIndex < 0) {
        mergedOrderItemArray.push({
          productId: productId,
          productName: "",
          category: "dress",
          price: 0,
          picture: "",
          size: size,
          quantity: requestedItem.quantity,
        });
      }
    }

    const itemArrayToOrder: IOrderItem[] = [];

    for (const requestedItem of mergedOrderItemArray) {
      const product = await ProductModel.getProductById({
        productId: requestedItem.productId,
      });

      if (!product) {
        throw new Error(
          "Product " + requestedItem.productId + " is no longer available",
        );
      }

      const firstPicture =
        product.pictureArray.length > 0 ? product.pictureArray[0] : "";

      itemArrayToOrder.push({
        productId: product.productId,
        productName: product.name,
        category: product.category,
        price: product.price,
        picture: firstPicture,
        size: requestedItem.size,
        quantity: requestedItem.quantity,
      });
    }

    if (itemArrayToOrder.length === 0) {
      throw new Error("No items in order");
    }

    const orderId = randomUUID();
    const decrementedItemArray: IStockUpdate[] = [];

    for (const item of itemArrayToOrder) {
      const updatedProduct = await ProductModel.decrementStockAtomic({
        productId: item.productId,
        size: item.size,
        quantity: item.quantity,
      });

      if (!updatedProduct) {
        const restored =
          await OrderService.restoreStockArray(decrementedItemArray);

        if (!restored) {
          OrderService.emitStockUpdates(itemArrayToOrder);

          throw new Error(
            "Stock deduction failed and rollback was incomplete. Manual investigation is required.",
          );
        }

        throw new Error(
          "Sorry, " +
            item.productName +
            " in size " +
            item.size +
            " is out of stock or does not have " +
            item.quantity +
            " items available",
        );
      }


      decrementedItemArray.push({
        productId: item.productId,
        size: item.size,
        quantity: item.quantity,
        operationId: orderId + "_item_" + decrementedItemArray.length,
      });
    }

    let calculatedTotal = 0;

    for (const item of itemArrayToOrder) {
      calculatedTotal += item.price * item.quantity;
    }

    let createdOrder: IOrder;

    try {
      createdOrder = await OrderModel.createOrder({
        order: {
          orderId: orderId,
          userId: userId,
          customerName: customerName,
          customerPhone: customerPhone,
          itemArray: itemArrayToOrder,
          deliveryAddress: {
            name: address.name || customerName,
            phone: address.phone || customerPhone,
            street: address.street.trim(),
            city: address.city.trim(),
            pinCode: address.pinCode.trim(),
          },
          totalPrice: calculatedTotal,
          status: "placed",
          paymentMethod: "cashOnDelivery",
        },
      });
    } catch (error: unknown) {
      const restored =
        await OrderService.restoreStockArray(decrementedItemArray);

      if (!restored) {
        OrderService.emitStockUpdates(itemArrayToOrder);

        throw new Error(
          "Order creation failed and stock restoration was incomplete. Manual investigation is required.",
        );
      }
      throw error;
    }
    if (!input.itemArray || input.itemArray.length === 0) {
      try {
        await CartModel.clearCart({
          userId: userId,
        });
      } catch (error: unknown) {
        console.error(
          "Order was created, but cart clearing failed. Order ID:",
          createdOrder.orderId,
          error,
        );
      }
    }
    OrderService.emitStockUpdates(createdOrder.itemArray);
    return createdOrder;
  }

  public static async getOrderById(orderQuery: {
    orderId: string;
  }): Promise<IOrder | null> {
    const orderId = orderQuery.orderId ? orderQuery.orderId.trim() : "";

    if (!orderId) {
      throw new Error("Order ID is required");
    }

    return await OrderModel.getOrderById({
      orderId: orderId,
    });
  }

  public static async getOrderArrayByUserId(userQuery: {
    userId: string;
  }): Promise<IOrder[]> {
    const userId = userQuery.userId ? userQuery.userId.trim() : "";

    if (!userId) {
      throw new Error("User ID is required");
    }

    return await OrderModel.getOrderArrayByUserId({
      userId: userId,
    });
  }

  public static async getAllOrderArray(): Promise<IOrder[]> {
    return await OrderModel.getAllOrderArray();
  }

  public static async updateOrderStatus(statusUpdate: {
    orderUpdate: {
      orderId: string;
      status: "placed" | "shipped" | "delivered" | "cancelled";
    };
  }): Promise<IOrder | null> {
    const update = statusUpdate.orderUpdate;

    if (!update.orderId || !update.status) {
      throw new Error("Order ID and new status are required");
    }

    const orderId = update.orderId.trim();

    const validStatusArray = ["placed", "shipped", "delivered", "cancelled"];

    if (!validStatusArray.includes(update.status)) {
      throw new Error(
        "Invalid status. Must be placed, shipped, delivered, or cancelled",
      );
    }

    const currentOrder = await OrderModel.getOrderById({
      orderId: orderId,
    });

    if (!currentOrder) {
      throw new Error("Order not found");
    }

    if (update.status === currentOrder.status) {
      return currentOrder;
    }

    if (
      currentOrder.stockRestorationPending &&
      update.status !== "cancelled"
    ) {
      throw new Error(
        "Order cancellation is in progress. Please retry after it completes.",
      );
    }

    if (update.status === "cancelled") {
      if (currentOrder.status !== "placed") {
        throw new Error("Only placed orders can be cancelled");
      }

      return await OrderService.cancelOrderWithStockRestoration(orderId);
    }

    if (currentOrder.status === "placed" && update.status === "shipped") {
      const updatedOrder = await OrderModel.updateOrderStatusIfCurrent({
        orderId: orderId,
        currentStatus: "placed",
        newStatus: "shipped",
      });

      if (!updatedOrder) {
        throw new Error(
          "Order status changed before the update could complete. Please refresh and try again.",
        );
      }

      return updatedOrder;
    }

    if (currentOrder.status === "shipped" && update.status === "delivered") {
      const updatedOrder = await OrderModel.updateOrderStatusIfCurrent({
        orderId: orderId,
        currentStatus: "shipped",
        newStatus: "delivered",
      });

      if (!updatedOrder) {
        throw new Error(
          "Order status changed before the update could complete. Please refresh and try again.",
        );
      }

      return updatedOrder;
    }

    throw new Error(
      "Invalid order status transition from " +
        currentOrder.status +
        " to " +
        update.status,
    );
  }
  public static async cancelOrder(cancelData: {
    cancelOrder: {
      orderId: string;
      userId: string;
    };
  }): Promise<IOrder> {
    const input = cancelData.cancelOrder;

    if (!input.orderId || !input.userId) {
      throw new Error("Order ID and User ID are required");
    }

    const orderId = input.orderId.trim();
    const userId = input.userId.trim();

    const order = await OrderModel.getOrderById({
      orderId: orderId,
    });

    if (!order) {
      throw new Error("Order not found");
    }

    if (order.userId !== userId) {
      throw new Error("You are not authorized to cancel this order");
    }

    if (order.status !== "placed") {
      throw new Error("Cannot cancel order once it has been " + order.status);
    }

    return await OrderService.cancelOrderWithStockRestoration(orderId);
  }
}
