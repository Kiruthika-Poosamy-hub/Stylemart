
import type { Request, Response } from "express";
import { CartService } from "../services/cart_service.js";
import type { IAuthTokenPayload } from "../middleware/auth_middleware.js";

export class CartController {
  public static async ioGetCart(req: Request, res: Response): Promise<void> {
    try {
      const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

      if (!authUser) {
        res.status(401).json({
          success: false,
          message: "Authentication is required"
        });
        return;
      }

      const cart = await CartService.getCart({
        userId: authUser.userId
      });

      res.status(200).json({
        success: true,
        data: cart
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to retrieve cart";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioAddToCart(req: Request, res: Response): Promise<void> {
    try {
      const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

      if (!authUser) {
        res.status(401).json({
          success: false,
          message: "Authentication is required"
        });
        return;
      }

      const cartItemInput = req.body.cartItem || req.body;
      const cart = await CartService.addToCart({
        cartItem: {
          ...cartItemInput,
          userId: authUser.userId
        }
      });

      res.status(200).json({
        success: true,
        message: "Item added to cart",
        data: cart
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to add item to cart";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioUpdateCartItem(req: Request, res: Response): Promise<void> {
    try {
      const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

      if (!authUser) {
        res.status(401).json({
          success: false,
          message: "Authentication is required"
        });
        return;
      }

      const cartItemUpdate = req.body.cartItem || req.body;
      const cart = await CartService.updateCartItem({
        cartItem: {
          ...cartItemUpdate,
          userId: authUser.userId
        }
      });

      res.status(200).json({
        success: true,
        message: "Cart updated",
        data: cart
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to update cart";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioRemoveFromCart(req: Request, res: Response): Promise<void> {
    try {
      const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

      if (!authUser) {
        res.status(401).json({
          success: false,
          message: "Authentication is required"
        });
        return;
      }

      const cartItemRemove = req.body.cartItem || req.body;
      const cart = await CartService.removeFromCart({
        cartItem: {
          ...cartItemRemove,
          userId: authUser.userId
        }
      });

      res.status(200).json({
        success: true,
        message: "Item removed from cart",
        data: cart
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to remove item from cart";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioAddToWishlist(req: Request, res: Response): Promise<void> {
    try {
      const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

      if (!authUser) {
        res.status(401).json({
          success: false,
          message: "Authentication is required"
        });
        return;
      }

      const wishlistItemInput = req.body.wishlistItem || req.body;
      const cart = await CartService.addToWishlist({
        wishlistItem: {
          ...wishlistItemInput,
          userId: authUser.userId
        }
      });

      res.status(200).json({
        success: true,
        message: "Item added to wishlist",
        data: cart
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to add to wishlist";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioRemoveFromWishlist(req: Request, res: Response): Promise<void> {
    try {
      const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

      if (!authUser) {
        res.status(401).json({
          success: false,
          message: "Authentication is required"
        });
        return;
      }

      const wishlistItemRemove = req.body.wishlistItem || req.body;
      const cart = await CartService.removeFromWishlist({
        wishlistItem: {
          ...wishlistItemRemove,
          userId: authUser.userId
        }
      });

      res.status(200).json({
        success: true,
        message: "Item removed from wishlist",
        data: cart
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to remove from wishlist";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioMoveWishlistToCart(req: Request, res: Response): Promise<void> {
    try {
      const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

      if (!authUser) {
        res.status(401).json({
          success: false,
          message: "Authentication is required"
        });
        return;
      }

      const wishlistMove = req.body.wishlistMove || req.body;
      const cart = await CartService.moveWishlistToCart({
        wishlistMove: {
          ...wishlistMove,
          userId: authUser.userId
        }
      });

      res.status(200).json({
        success: true,
        message: "Item moved from wishlist to cart",
        data: cart
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to move item to cart";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioClearCart(req: Request, res: Response): Promise<void> {
    try {
      const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

      if (!authUser) {
        res.status(401).json({
          success: false,
          message: "Authentication is required"
        });
        return;
      }

      await CartService.clearCart({
        userId: authUser.userId
      });

      res.status(200).json({
        success: true,
        message: "Cart cleared"
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to clear cart";

      res.status(400).json({
        success: false,
        message: message
      });
    }
  }
}
