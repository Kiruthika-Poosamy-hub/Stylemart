import mongoose, { Schema } from "mongoose";
import { randomUUID } from "node:crypto";

export interface ICartItem {
  productId: string;
  size: string;
  quantity: number;
}

export interface IWishlistItem {
  productId: string;
  size: string;
}

export interface ICart {
  cartId: string;
  userId: string;
  itemArray: ICartItem[];
  wishlistArray: IWishlistItem[];
  createdAt: Date;
  updatedAt: Date;
}

export interface ICartInput {
  userId: string;
  itemArray: ICartItem[];
  wishlistArray: IWishlistItem[];
}

const cartSchema = new Schema<ICart>(
  {
    cartId: {
      type: String,
      required: true,
      unique: true,
      default: function (): string {
        return randomUUID().toString();
      }
    },
    userId: {
      type: String,
      required: true,
      unique: true,
      trim: true
    },
    itemArray: {
      type: [
        {
          productId: {
            type: String,
            required: true
          },
          size: {
            type: String,
            required: true
          },
          quantity: {
            type: Number,
            required: true,
            min: 1
          }
        }
      ],
      default: []
    },
    wishlistArray: {
      type: [
        {
          productId: {
            type: String,
            required: true
          },
          size: {
            type: String,
            required: true
          }
        }
      ],
      default: []
    }
  },
  {
    timestamps: true,
    collection: "cart"
  }
);

const cartMongooseModel: mongoose.Model<ICart> =
  (mongoose.models.Cart as mongoose.Model<ICart>) ||
  mongoose.model<ICart>("Cart", cartSchema);

export class CartModel {
  public static async getCartByUserId(cartQuery: {
    userId: string;
  }): Promise<ICart | null> {
    const cart = await cartMongooseModel
      .findOne({ userId: cartQuery.userId })
      .lean<ICart>()
      .exec();

    return cart;
  }

  public static async createCart(cartData: {
    cart: ICartInput;
  }): Promise<ICart> {
    const cart = await cartMongooseModel.create(cartData.cart);

    return cart.toObject() as ICart;
  }

  public static async updateCartItems(cartUpdate: {
    userId: string;
    itemArray: ICartItem[];
  }): Promise<ICart | null> {
    const cart = await cartMongooseModel
      .findOneAndUpdate(
        { userId: cartUpdate.userId },
        { $set: { itemArray: cartUpdate.itemArray } },
        {
          upsert: true,
          returnDocument: "after",
          setDefaultsOnInsert: true
        }
      )
      .lean<ICart>()
      .exec();

    return cart;
  }

  public static async updateWishlistItems(wishlistUpdate: {
    userId: string;
    wishlistArray: IWishlistItem[];
  }): Promise<ICart | null> {
    const cart = await cartMongooseModel
      .findOneAndUpdate(
        { userId: wishlistUpdate.userId },
        { $set: { wishlistArray: wishlistUpdate.wishlistArray } },
        {
          upsert: true,
          returnDocument: "after",
          setDefaultsOnInsert: true
        }
      )
      .lean<ICart>()
      .exec();

    return cart;
  }

  public static async removeProductReferences(productQuery: {
    productId: string;
  }): Promise<void> {
    await cartMongooseModel
      .updateMany(
        {
          $or: [
            { "itemArray.productId": productQuery.productId },
            { "wishlistArray.productId": productQuery.productId }
          ]
        },
        {
          $pull: {
            itemArray: { productId: productQuery.productId },
            wishlistArray: { productId: productQuery.productId }
          }
        }
      )
      .exec();
  }

  public static async clearCart(cartQuery: {
    userId: string;
  }): Promise<void> {
    await cartMongooseModel
      .findOneAndUpdate(
        { userId: cartQuery.userId },
        { $set: { itemArray: [] } }
      )
      .exec();
  }
}
