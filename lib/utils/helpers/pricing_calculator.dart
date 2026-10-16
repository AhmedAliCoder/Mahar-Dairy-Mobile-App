class TPricingCalculator {
  //--Calculate Price based on tax and shiping
  static double calculateTotalPrice(double productPrice, String location) {
    double taxRate = getTaxRateForLocation(location);
    double taxAmount = productPrice + taxRate;
    double shippingCost = getShippingCost(location);
    double totalPrice = productPrice + taxAmount + shippingCost;

    return totalPrice;
  }

  //Calculate Shipping Cost
  static String calculateShippingCost(double productPrice, String location) {
    double shippingCost = getShippingCost(location);
    return shippingCost.toStringAsFixed(2);
  }

  //Calculate Tax
  static String calculateTax(double productPrice, String location) {
    double taxRate = getTaxRateForLocation(location);
    double taxAmount = productPrice + taxRate;
    return taxAmount.toStringAsFixed(2);
  }

  static double getTaxRateForLocation(String location) {
    //lockup the tax rate for the give location from a tax database or API
    //Return the appropriate tax Rate .
    return 0.10;
  }

  static double getShippingCost(String location) {
    //lockup the tax rate for the give location from a tax database or API
    //Return the appropriate tax Rate .
    return 5.00;
  }

  //sum all cart values and return total amount
}
