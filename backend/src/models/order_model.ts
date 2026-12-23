import mongoose, { Schema } from "mongoose";
import { randomUUID } from "node:crypto";

export interface IOrderItem {
  productId: string;
  productName: string;
  category: "dress" | "slipper";
  price: number;
  picture: string;
  size: string;
  quantity: number;
}

export interface IDeliveryAddress {
  name: string;
  phone: string;
  street: string;
  city: string;
  pinCode: string;
}

export interface IOrder {
  orderId: string;
  userId: string;
  customerName: string;
  customerPhone: string;
  itemArray: IOrderItem[];
  deliveryAddress: IDeliveryAddress;
  totalPrice: number;
  status: "placed" | "shipped" | "delivered" | "cancelled";
  stockRestorationPending?: boolean;
  paymentMethod: "cashOnDelivery";
  createdAt: Date;
  updatedAt: Date;
}

export interface IOrderInput {
  orderId?: string;
  userId: string;
  customerName: string;
  customerPhone: string;
  itemArray: IOrderItem[];
  deliveryAddress: IDeliveryAddress;
  totalPrice: number;
  status?: "placed" | "shipped" | "delivered" | "cancelled";
  paymentMethod?: "cashOnDelivery";
}

const orderSchema = new Schema<IOrder>(
  {
    orderId: {
      type: String,
      required: true,
      unique: true,
      default: function (): string {
        return randomUUID().toString();
      },
    },
    userId: {
      type: String,
      required: true,
      trim: true,
    },
    customerName: {
      type: String,
      required: true,
      trim: true,
    },
    customerPhone: {
      type: String,
      required: true,
      trim: true,
    },
    itemArray: {
      type: [
        {
          productId: {
            type: String,
            required: true,
          },
          productName: {
            type: String,
            required: true,
          },
          category: {
            type: String,
            required: true,
            enum: ["dress", "slipper"],
          },
          price: {
            type: Number,
            required: true,
          },
          picture: {
            type: String,
            default: "",
          },
          size: {
            type: String,
            required: true,
          },
          quantity: {
            type: Number,
            required: true,
            min: 1,
          },
        },
      ],
      required: true,
    },
    deliveryAddress: {
      name: {
        type: String,
        required: true,
        trim: true,
      },
      phone: {
        type: String,
        required: true,
        trim: true,
      },
      street: {
        type: String,
        required: true,
        trim: true,
      },
      city: {
        type: String,
        required: true,
        trim: true,
      },
      pinCode: {
        type: String,
        required: true,
        trim: true,
      },
    },
    totalPrice: {
      type: Number,
      required: true,
      min: 0,
    },
    status: {
      type: String,
      required: true,
      enum: ["placed", "shipped", "delivered", "cancelled"],
      default: "placed",
    },
    stockRestorationPending: {
      type: Boolean,
      default: false,
    },
    paymentMethod: {
      type: String,
      required: true,
      default: "cashOnDelivery",
    },
  },
  {
    timestamps: true,
    collection: "order",
  },
);

orderSchema.index(
  {
    userId: 1,
    status: 1,
    "itemArray.productId": 1,
  },
  {
    name: "user_status_product_review",
  },
);

const orderMongooseModel: mongoose.Model<IOrder> =
  (mongoose.models.Order as mongoose.Model<IOrder>) ||
  mongoose.model<IOrder>("Order", orderSchema);

export class OrderModel {
  public static async createOrder(orderData: {
    order: IOrderInput;
  }): Promise<IOrder> {
    const order = await orderMongooseModel.create(orderData.order);

    return order.toObject() as IOrder;
  }

  public static async getOrderById(orderQuery: {
    orderId: string;
  }): Promise<IOrder | null> {
    const order = await orderMongooseModel
      .findOne({ orderId: orderQuery.orderId })
      .lean<IOrder>()
      .exec();

    return order;
  }

  public static async getOrderArrayByUserId(userQuery: {
    userId: string;
  }): Promise<IOrder[]> {
    const orderArray = await orderMongooseModel
      .find({ userId: userQuery.userId })
      .sort({ createdAt: -1 })
      .lean<IOrder[]>()
      .exec();

    return orderArray;
  }
  public static async getLatestCustomerNameArray(nameQuery: {
    userIdArray: string[];
  }): Promise<
    {
      userId: string;
      customerName: string;
    }[]
  > {
    const userIdArray = nameQuery.userIdArray;
    if (userIdArray.length === 0) {
      return [];
    }
    const customerNameArray = await orderMongooseModel.aggregate([
      {
        $match: {
          userId: { $in: userIdArray },
          customerName: { $nin: ["", null] },
        },
      },
      {
        $sort: { createdAt: -1 },
      },
      {
        $group: {
          _id: "$userId",
          customerName: { $first: "$customerName" },
        },
      },
      {
        $project: {
          _id: 0,
          userId: "$_id",
          customerName: 1,
        },
      },
    ]);
    return customerNameArray;
  }
  public static async getAllOrderArray(): Promise<IOrder[]> {
    const orderArray = await orderMongooseModel
      .find()
      .sort({ createdAt: -1 })
      .lean<IOrder[]>()
      .exec();

    return orderArray;
  }
  public static async startStockRestoration(orderUpdate: {
    orderId: string;
  }): Promise<IOrder | null> {
    const order = await orderMongooseModel
      .findOneAndUpdate(
        {
          orderId: orderUpdate.orderId,
          status: "placed",
        },
        {
          $set: {
            stockRestorationPending: true,
          },
        },
        {
          returnDocument: "after",
          runValidators: true,
        },
      )
      .lean<IOrder>()
      .exec();

    return order;
  }

  public static async completeStockRestoration(orderUpdate: {
    orderId: string;
  }): Promise<IOrder | null> {
    const order = await orderMongooseModel
      .findOneAndUpdate(
        {
          orderId: orderUpdate.orderId,
          status: "placed",
          stockRestorationPending: true,
        },
        {
          $set: {
            status: "cancelled",
            stockRestorationPending: false,
          },
        },
        {
          returnDocument: "after",
          runValidators: true,
        },
      )
      .lean<IOrder>()
      .exec();

    return order;
  }

  public static async updateOrderStatusIfCurrent(statusUpdate: {
    orderId: string;
    currentStatus: "placed" | "shipped" | "delivered" | "cancelled";
    newStatus: "placed" | "shipped" | "delivered" | "cancelled";
  }): Promise<IOrder | null> {
    const order = await orderMongooseModel
      .findOneAndUpdate(
        {
          orderId: statusUpdate.orderId,
          status: statusUpdate.currentStatus,
          stockRestorationPending: {
            $ne: true,
          },
        },
        {
          $set: {
            status: statusUpdate.newStatus,
          },
        },
        {
          returnDocument: "after",
          runValidators: true,
        },
      )
      .lean<IOrder>()
      .exec();

    return order;
  }

  public static async getOrderArrayByDateRange(dateQuery: {
    startDate: Date;
    endDate: Date;
  }): Promise<IOrder[]> {
    const orderArray = await orderMongooseModel
      .find({
        createdAt: {
          $gte: dateQuery.startDate,
          $lte: dateQuery.endDate,
        },
      })
      .sort({ createdAt: -1 })
      .lean<IOrder[]>()
      .exec();

    return orderArray;
  }

  public static async getDeliveredOrderByUserAndProduct(query: {
    userId: string;
    productId: string;
  }): Promise<IOrder | null> {
    const order = await orderMongooseModel
      .findOne({
        userId: query.userId,
        status: "delivered",
        "itemArray.productId": query.productId,
      })
      .lean<IOrder>()
      .exec();

    return order;
  }

  public static async getTopSellingSummary(summaryQuery: {
    limit: number;
    startDate?: Date;
    endDate?: Date;
  }): Promise<
    {
      productId: string;
      productName: string;
      totalQuantitySold: number;
      totalRevenue: number;
    }[]
  > {
    const matchQuery: {
      status: { $in: string[] };
      createdAt?: {
        $gte?: Date;
        $lte?: Date;
      };
    } = {
      status: { $in: ["placed", "shipped", "delivered"] },
    };

    if (summaryQuery.startDate || summaryQuery.endDate) {
      matchQuery.createdAt = {};

      if (summaryQuery.startDate) {
        matchQuery.createdAt.$gte = summaryQuery.startDate;
      }

      if (summaryQuery.endDate) {
        matchQuery.createdAt.$lte = summaryQuery.endDate;
      }
    }

    const result = await orderMongooseModel.aggregate([
      {
        $match: matchQuery,
      },
      {
        $unwind: "$itemArray",
      },
      {
        $group: {
          _id: "$itemArray.productId",
          productName: { $first: "$itemArray.productName" },
          totalQuantitySold: { $sum: "$itemArray.quantity" },
          totalRevenue: {
            $sum: { $multiply: ["$itemArray.price", "$itemArray.quantity"] },
          },
        },
      },
      {
        $project: {
          _id: 0,
          productId: "$_id",
          productName: 1,
          totalQuantitySold: 1,
          totalRevenue: 1,
        },
      },
      {
        $sort: { totalQuantitySold: -1 },
      },
      {
        $limit: summaryQuery.limit,
      },
    ]);

    return result;
  }
}
