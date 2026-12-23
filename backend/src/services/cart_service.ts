
import { CartModel } from "../models/cart_model.js";
import { ProductModel } from "../models/product_model.js";

export interface IEnrichedCartItem {
  productId: string;
  productName: string;
  category: "dress" | "slipper";
  price: number;
  picture: string;
  size: string;
  quantity: number;
  subtotal: number;
  availableStock: number;
}

export interface IEnrichedWishlistItem {
  productId: string;
  productName: string;
  category: "dress" | "slipper";
  price: number;
  picture: string;
  size: string;
  inStock: boolean;
}

export interface IEnrichedCart {
  cartId: string;
  userId: string;
  itemArray: IEnrichedCartItem[];
  wishlistArray: IEnrichedWishlistItem[];
  totalPrice: number;
  totalQuantity: number;
}

export class CartService {
  private static async getOrCreateCart(userId: string) {
    let cart = await CartModel.getCartByUserId({
      userId: userId
    });

    if (!cart) {
      cart = await CartModel.createCart({
        cart: {
          userId: userId,
          itemArray: [],
          wishlistArray: []
        }
      });
    }

    return cart;
  }

  private static getStockQuantity(
    stockArray: Array<{ size: string; quantity: number }>,
    size: string
  ): number {
    const stockItem = stockArray.find(function (item) {
      return item.size === size;
    });

    return stockItem ? stockItem.quantity : 0;
  }

  private static getFirstPicture(pictureArray: string[]): string {
    if (pictureArray.length === 0) {
      return "";
    }

    return pictureArray[0];
  }

  private static validateQuantity(
    quantity: number,
    allowZero: boolean
  ): void {
    if (!Number.isInteger(quantity)) {
      throw new Error("Quantity must be a whole number");
    }

    if (allowZero && quantity >= 0) {
      return;
    }

    if (!allowZero && quantity > 0) {
      return;
    }

    throw new Error(
      allowZero
        ? "Quantity cannot be negative"
        : "Quantity must be greater than zero"
    );
  }

  public static async getCart(cartQuery: {
    userId: string;
  }): Promise<IEnrichedCart> {
    const userId = cartQuery.userId ? cartQuery.userId.trim() : "";

    if (!userId) {
      throw new Error("User ID is required to fetch cart");
    }

    const cart = await CartService.getOrCreateCart(userId);

    const productIdArray = Array.from(
      new Set([
        ...cart.itemArray.map(function (item) {
          return item.productId;
        }),
        ...cart.wishlistArray.map(function (wishlistItem) {
          return wishlistItem.productId;
        })
      ])
    );

    const productArray = await ProductModel.getProductArrayByIdArray({
      productIdArray: productIdArray
    });

    const productMap = new Map();

    for (const product of productArray) {
      productMap.set(product.productId, product);
    }

    const enrichedItemArray: IEnrichedCartItem[] = [];
    let grandTotal = 0;
    let totalQuantity = 0;

    for (const item of cart.itemArray) {
      const product = productMap.get(item.productId);

      if (!product) {
        continue;
      }

      const availableStock = CartService.getStockQuantity(
        product.stockArray,
        item.size
      );

      const subtotal = product.price * item.quantity;

      enrichedItemArray.push({
        productId: product.productId,
        productName: product.name,
        category: product.category,
        price: product.price,
        picture: CartService.getFirstPicture(product.pictureArray),
        size: item.size,
        quantity: item.quantity,
        subtotal: subtotal,
        availableStock: availableStock
      });

      grandTotal += subtotal;
      totalQuantity += item.quantity;
    }

    const enrichedWishlistItemArray: IEnrichedWishlistItem[] = [];

    for (const wishlistItem of cart.wishlistArray) {
      const product = productMap.get(wishlistItem.productId);

      if (!product) {
        continue;
      }

      const availableStock = CartService.getStockQuantity(
        product.stockArray,
        wishlistItem.size
      );

      enrichedWishlistItemArray.push({
        productId: product.productId,
        productName: product.name,
        category: product.category,
        price: product.price,
        picture: CartService.getFirstPicture(product.pictureArray),
        size: wishlistItem.size,
        inStock: availableStock > 0
      });
    }

    return {
      cartId: cart.cartId,
      userId: cart.userId,
      itemArray: enrichedItemArray,
      wishlistArray: enrichedWishlistItemArray,
      totalPrice: grandTotal,
      totalQuantity: totalQuantity
    };
  }

  public static async addToCart(cartInput: {
    cartItem: {
      userId: string;
      productId: string;
      size: string;
      quantity: number;
    };
  }): Promise<IEnrichedCart> {
    const input = cartInput.cartItem;

    if (!input.userId || !input.productId || !input.size) {
      throw new Error("User ID, product ID, and size are required");
    }

    const userId = input.userId.trim();
    const productId = input.productId.trim();
    const size = input.size.trim();

    CartService.validateQuantity(input.quantity, false);

    const product = await ProductModel.getProductById({
      productId: productId
    });

    if (!product) {
      throw new Error("Product not found");
    }

    const availableStock = CartService.getStockQuantity(
      product.stockArray,
      size
    );

    if (availableStock <= 0) {
      throw new Error("Selected size is out of stock");
    }

    const cart = await CartService.getOrCreateCart(userId);
    const currentItemArray = [...cart.itemArray];

    const existingIndex = currentItemArray.findIndex(function (cartItem) {
      return cartItem.productId === productId && cartItem.size === size;
    });

    if (existingIndex >= 0) {
      const newQuantity =
        currentItemArray[existingIndex].quantity + input.quantity;

      if (newQuantity > availableStock) {
        throw new Error(
          "Cannot add more. Only " + availableStock + " items available in stock"
        );
      }

      currentItemArray[existingIndex].quantity = newQuantity;
    }

    if (existingIndex < 0) {
      if (input.quantity > availableStock) {
        throw new Error(
          "Cannot add " +
            input.quantity +
            ". Only " +
            availableStock +
            " items available in stock"
        );
      }

      currentItemArray.push({
        productId: productId,
        size: size,
        quantity: input.quantity
      });
    }

    await CartModel.updateCartItems({
      userId: userId,
      itemArray: currentItemArray
    });

    return await CartService.getCart({
      userId: userId
    });
  }

  public static async updateCartItem(cartUpdate: {
    cartItem: {
      userId: string;
      productId: string;
      size: string;
      quantity: number;
    };
  }): Promise<IEnrichedCart> {
    const input = cartUpdate.cartItem;

    if (!input.userId || !input.productId || !input.size) {
      throw new Error("User ID, product ID, and size are required");
    }

    CartService.validateQuantity(input.quantity, true);

    const userId = input.userId.trim();
    const productId = input.productId.trim();
    const size = input.size.trim();

    const cart = await CartModel.getCartByUserId({
      userId: userId
    });

    if (!cart) {
      throw new Error("Cart not found");
    }

    let currentItemArray = [...cart.itemArray];

    if (input.quantity === 0) {
      currentItemArray = currentItemArray.filter(function (cartItem) {
        return !(
          cartItem.productId === productId &&
          cartItem.size === size
        );
      });
    }

    if (input.quantity > 0) {
      const product = await ProductModel.getProductById({
        productId: productId
      });

      if (!product) {
        throw new Error("Product not found");
      }

      const availableStock = CartService.getStockQuantity(
        product.stockArray,
        size
      );

      if (input.quantity > availableStock) {
        throw new Error(
          "Requested quantity exceeds available stock (" +
            availableStock +
            ")"
        );
      }

      const existingIndex = currentItemArray.findIndex(function (cartItem) {
        return cartItem.productId === productId && cartItem.size === size;
      });

      if (existingIndex >= 0) {
        currentItemArray[existingIndex].quantity = input.quantity;
      }
    }

    await CartModel.updateCartItems({
      userId: userId,
      itemArray: currentItemArray
    });

    return await CartService.getCart({
      userId: userId
    });
  }

  public static async removeFromCart(removeInput: {
    cartItem: {
      userId: string;
      productId: string;
      size: string;
    };
  }): Promise<IEnrichedCart> {
    const input = removeInput.cartItem;

    if (!input.userId || !input.productId || !input.size) {
      throw new Error("User ID, product ID, and size are required");
    }

    const userId = input.userId.trim();
    const productId = input.productId.trim();
    const size = input.size.trim();

    const cart = await CartModel.getCartByUserId({
      userId: userId
    });

    if (!cart) {
      throw new Error("Cart not found");
    }

    const filteredItemArray = cart.itemArray.filter(function (cartItem) {
      return !(
        cartItem.productId === productId &&
        cartItem.size === size
      );
    });

    await CartModel.updateCartItems({
      userId: userId,
      itemArray: filteredItemArray
    });

    return await CartService.getCart({
      userId: userId
    });
  }

  public static async addToWishlist(wishlistInput: {
    wishlistItem: {
      userId: string;
      productId: string;
      size: string;
    };
  }): Promise<IEnrichedCart> {
    const input = wishlistInput.wishlistItem;

    if (!input.userId || !input.productId) {
      throw new Error("User ID and product ID are required");
    }

    const userId = input.userId.trim();
    const productId = input.productId.trim();
    const size = input.size ? input.size.trim() : "Default";

    const product = await ProductModel.getProductById({
      productId: productId
    });

    if (!product) {
      throw new Error("Product not found");
    }

    const cart = await CartService.getOrCreateCart(userId);
    const currentWishlistArray = [...cart.wishlistArray];

    const exists = currentWishlistArray.some(function (wishlistItem) {
      return (
        wishlistItem.productId === productId &&
        wishlistItem.size === size
      );
    });

    if (!exists) {
      currentWishlistArray.push({
        productId: productId,
        size: size
      });

      await CartModel.updateWishlistItems({
        userId: userId,
        wishlistArray: currentWishlistArray
      });
    }

    return await CartService.getCart({
      userId: userId
    });
  }

  public static async removeFromWishlist(removeInput: {
    wishlistItem: {
      userId: string;
      productId: string;
      size?: string;
    };
  }): Promise<IEnrichedCart> {
    const input = removeInput.wishlistItem;

    if (!input.userId || !input.productId) {
      throw new Error("User ID and product ID are required");
    }

    const userId = input.userId.trim();
    const productId = input.productId.trim();
    const size = input.size ? input.size.trim() : "";

    const cart = await CartModel.getCartByUserId({
      userId: userId
    });

    if (!cart) {
      throw new Error("Cart not found");
    }

    const filteredWishlistArray = cart.wishlistArray.filter(
      function (wishlistItem) {
        if (size) {
          return !(
            wishlistItem.productId === productId &&
            wishlistItem.size === size
          );
        }

        return wishlistItem.productId !== productId;
      }
    );

    await CartModel.updateWishlistItems({
      userId: userId,
      wishlistArray: filteredWishlistArray
    });

    return await CartService.getCart({
      userId: userId
    });
  }

  public static async moveWishlistToCart(moveInput: {
    wishlistMove: {
      userId: string;
      productId: string;
      size: string;
      quantity?: number;
    };
  }): Promise<IEnrichedCart> {
    const input = moveInput.wishlistMove;

    const quantity = input.quantity === undefined ? 1 : input.quantity;

    CartService.validateQuantity(quantity, false);

    const updatedCart = await CartService.addToCart({
      cartItem: {
        userId: input.userId,
        productId: input.productId,
        size: input.size,
        quantity: quantity
      }
    });

    await CartService.removeFromWishlist({
      wishlistItem: {
        userId: input.userId,
        productId: input.productId,
        size: input.size
      }
    });

    return updatedCart;
  }

  public static async clearCart(cartQuery: {
    userId: string;
  }): Promise<void> {
    await CartModel.clearCart({
      userId: cartQuery.userId
    });
  }
}
