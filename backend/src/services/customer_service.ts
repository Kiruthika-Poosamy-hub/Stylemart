import {
  UserModel,
  type IUserCustomer
} from "../models/user_model.js";

export class CustomerService {
  public static async getCustomerArray(customerQuery: {
    searchKeyword?: string;
  }): Promise<IUserCustomer[]> {
    const searchKeyword = customerQuery.searchKeyword
      ? customerQuery.searchKeyword.trim()
      : "";

    if (searchKeyword.length > 100) {
      throw new Error("Search keyword cannot exceed 100 characters");
    }

    const customerArray = await UserModel.getCustomerArray({
      searchKeyword: searchKeyword
    });

    return customerArray;
  }
}
