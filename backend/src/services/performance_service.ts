
import { OrderModel } from "../models/order_model.js";
import { ProductModel } from "../models/product_model.js";

export interface IPerformanceQuery {
  startDate?: string;
  endDate?: string;
}

export interface ILowStockItem {
  productId: string;
  productName: string;
  category: "dress" | "slipper";
  size: string;
  quantity: number;
}

export interface ITopSellingProduct {
  productId: string;
  productName: string;
  totalQuantitySold: number;
  totalRevenue: number;
}

export interface IPerformanceReport {
  startDate: string;
  endDate: string;
  totalOrders: number;
  totalRevenue: number;
  topSellingProductArray: ITopSellingProduct[];
  lowStockItemArray: ILowStockItem[];
}

const LOW_STOCK_THRESHOLD = 5;

export class PerformanceService {
  public static async getPerformanceReport(queryData: {
    performanceQuery?: IPerformanceQuery;
  }): Promise<IPerformanceReport> {
    const query = queryData.performanceQuery || {};

    let startDate = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);

    if (query.startDate) {
      const parsedStartDate = new Date(query.startDate);

      if (isNaN(parsedStartDate.getTime())) {
        throw new Error("Invalid start date");
      }

      startDate = parsedStartDate;
    }

    let endDate = new Date();

    if (query.endDate) {
      const parsedEndDate = new Date(query.endDate);

      if (isNaN(parsedEndDate.getTime())) {
        throw new Error("Invalid end date");
      }

      endDate = parsedEndDate;
    }

    if (startDate > endDate) {
      throw new Error("Start date cannot be later than end date");
    }

    const orderArray = await OrderModel.getOrderArrayByDateRange({
      startDate: startDate,
      endDate: endDate
    });

    const nonCancelledOrderArray = orderArray.filter(function (order) {
      return order.status !== "cancelled";
    });

    let revenueSum = 0;

    for (const order of nonCancelledOrderArray) {
      revenueSum += order.totalPrice;
    }

    const topSellingProductArray = await OrderModel.getTopSellingSummary({
      limit: 5,
      startDate: startDate,
      endDate: endDate
    });

    const productArray = await ProductModel.getProductArray({});
    const lowStockItemArray: ILowStockItem[] = [];

    for (const product of productArray) {
      for (const stock of product.stockArray) {
        if (stock.quantity <= LOW_STOCK_THRESHOLD) {
          lowStockItemArray.push({
            productId: product.productId,
            productName: product.name,
            category: product.category,
            size: stock.size,
            quantity: stock.quantity
          });
        }
      }
    }

    lowStockItemArray.sort(function (a, b) {
      return a.quantity - b.quantity;
    });

    return {
      startDate: startDate.toISOString(),
      endDate: endDate.toISOString(),
      totalOrders: nonCancelledOrderArray.length,
      totalRevenue: revenueSum,
      topSellingProductArray: topSellingProductArray,
      lowStockItemArray: lowStockItemArray
    };
  }
}
