import type { Request, Response } from "express";
import { CustomerService } from "../services/customer_service.js";

export class CustomerController {
  public static async ioGetCustomerArray(
    req: Request,
    res: Response
  ): Promise<void> {
    try {
      const customerQuery = req.body.customerQuery || req.body || {};

      const customerArray = await CustomerService.getCustomerArray({
        searchKeyword: customerQuery.searchKeyword
      });

      res.status(200).json({
        success: true,
        data: customerArray
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to fetch customers";

      const status = message ===
        "Search keyword cannot exceed 100 characters"
        ? 400
        : 500;

      res.status(status).json({
        success: false,
        message: message
      });
    }
  }
}
