
import { ProductModel } from "../models/product_model.js";

export class SeedService {
  public static async seedInitialData(): Promise<{
    success: boolean;
    message: string;
  }> {
    const existingProductArray = await ProductModel.getProductArray({});

    const sampleProductArray = [
      {
        name: "Cotton Kurti",
        pictureArray: [
          "/uploads/products/cotton_kurti/image_1.jpg",
          "/uploads/products/cotton_kurti/image_2.jpg",
          "/uploads/products/cotton_kurti/image_3.jpg",
          "/uploads/products/cotton_kurti/image_4.jpg"
        ]
      },
      {
        name: "Flower Frock",
        pictureArray: [
          "/uploads/products/flower_frock/image_1.jpg",
          "/uploads/products/flower_frock/image_2.jpg",
          "/uploads/products/flower_frock/image_3.jpg",
          "/uploads/products/flower_frock/image_4.jpg"
        ]
      },
      {
        name: "Daily Kurti",
        pictureArray: [
          "/uploads/products/daily_kurti/image_1.jpg",
          "/uploads/products/daily_kurti/image_2.jpg",
          "/uploads/products/daily_kurti/image_3.jpg",
          "/uploads/products/daily_kurti/image_4.jpg"
        ]
      },
      {
        name: "Pink Frock",
        pictureArray: [
          "/uploads/products/pink_frock/image_1.jpg",
          "/uploads/products/pink_frock/image_2.jpg",
          "/uploads/products/pink_frock/image_3.jpg",
          "/uploads/products/pink_frock/image_4.jpg"
        ]
      },
      {
        name: "Pink Slippers",
        pictureArray: [
          "/uploads/products/pink_slippers/image_1.jpg",
          "/uploads/products/pink_slippers/image_2.jpg",
          "/uploads/products/pink_slippers/image_3.jpg",
          "/uploads/products/pink_slippers/image_4.jpg"
        ]
      },
      {
        name: "Daily Chappals",
        pictureArray: [
          "/uploads/products/daily_chappals/image_1.jpg",
          "/uploads/products/daily_chappals/image_2.jpg",
          "/uploads/products/daily_chappals/image_3.jpg",
          "/uploads/products/daily_chappals/image_4.jpg"
        ]
      },
      {
        name: "Home Slippers",
        pictureArray: [
          "/uploads/products/home_slippers/image_1.jpg",
          "/uploads/products/home_slippers/image_2.jpg",
          "/uploads/products/home_slippers/image_3.jpg",
          "/uploads/products/home_slippers/image_4.jpg"
        ]
      },
      {
        name: "Rubber Chappals",
        pictureArray: [
          "/uploads/products/rubber_chappals/image_1.jpg",
          "/uploads/products/rubber_chappals/image_2.jpg",
          "/uploads/products/rubber_chappals/image_3.jpg",
          "/uploads/products/rubber_chappals/image_4.jpg"
        ]
      }
    ];

    const productUpdateArray = [];

    for (const sampleProduct of sampleProductArray) {
      const matchingProductArray = existingProductArray.filter(
        function (product) {
          return product.name === sampleProduct.name;
        }
      );

      if (matchingProductArray.length > 1) {
        console.log(
          "Duplicate product names found: " + sampleProduct.name
        );

        return {
          success: false,
          message: "Duplicate product names found: " + sampleProduct.name
        };
      }

      if (matchingProductArray.length === 0) {
        continue;
      }

      const existingProduct = matchingProductArray[0];

      if (existingProduct.pictureArray.length > 0) {
        continue;
      }

      productUpdateArray.push({
        productId: existingProduct.productId,
        productName: existingProduct.name,
        pictureArray: sampleProduct.pictureArray
      });
    }

    for (const productUpdate of productUpdateArray) {
      const updatedProduct = await ProductModel.updateProduct({
        productId: productUpdate.productId,
        updateData: {
          pictureArray: productUpdate.pictureArray
        }
      });

      if (!updatedProduct) {
        console.log(
          "Failed to add default images: " + productUpdate.productName
        );

        return {
          success: false,
          message:
            "Failed to add default images: " + productUpdate.productName
        };
      }

      console.log(
        "Default images added: " + updatedProduct.name
      );
    }

    console.log("StyleMart product catalogue initialization completed.");

    return {
      success: true,
      message: "StyleMart product catalogue initialization completed."
    };
  }
}
