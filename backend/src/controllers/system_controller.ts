
import type { Request, Response } from "express";

export class SystemController {
  public static ioHealthCheck(
    ioReq: Request,
    ioRes: Response
  ): void {
    ioRes.status(200).json({
      success: true,
      message: "Shopping Mart API is running"
    });
  }
}
