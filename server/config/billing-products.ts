export type BillingCycle = "monthly" | "yearly" | "quarterly" | "six_monthly";

export type BillingProduct = {
  envKey: string;
  productId: string;
  kind: "plan" | "movein" | "support";
  plan?: string;
  band?: string;
  cycle?: BillingCycle;
  amountGbp: number;
  perSeat: boolean;
  /**
   * E21 (13 Oct 2026): personal-tier products sirf "personal" account_kind
   * khareed sakta hai (enforceAccountKind, billing-sync.ts — pehle se wired,
   * ab activate). Business workspace products (Basic/Pro/Business/Business
   * Pro) jaan-bojh kar untagged hain — guest checkout (ABSM Phase 49) abhi
   * bhi sign-in se pehle business plan khareed sakta hai; yeh field na tootay.
   */
  accountKind?: "personal" | "business";
};

export const BILLING_PRODUCTS: Record<string, BillingProduct> = {
  POLAR_PRODUCT_PLAN_BASIC_MONTHLY: {
    envKey: "POLAR_PRODUCT_PLAN_BASIC_MONTHLY",
    productId: "5e1c7b50-fee5-4214-873c-ad9f350476d9",
    kind: "plan",
    plan: "basic",
    cycle: "monthly",
    amountGbp: 40,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_BASIC_YEARLY: {
    envKey: "POLAR_PRODUCT_PLAN_BASIC_YEARLY",
    productId: "d3642ce7-a750-484c-940f-eb39039ed9c2",
    kind: "plan",
    plan: "basic",
    cycle: "yearly",
    amountGbp: 440,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_PRO_MONTHLY: {
    envKey: "POLAR_PRODUCT_PLAN_PRO_MONTHLY",
    productId: "df1aa320-346f-451b-a16a-e737c0703e12",
    kind: "plan",
    plan: "pro",
    cycle: "monthly",
    amountGbp: 105,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_PRO_YEARLY: {
    envKey: "POLAR_PRODUCT_PLAN_PRO_YEARLY",
    productId: "7d87a72e-6be6-4aa2-86d6-5eca3d448956",
    kind: "plan",
    plan: "pro",
    cycle: "yearly",
    amountGbp: 1155,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_BUSINESS_MONTHLY: {
    envKey: "POLAR_PRODUCT_PLAN_BUSINESS_MONTHLY",
    productId: "b12be1b1-a02d-4701-9475-08e796d99b69",
    kind: "plan",
    plan: "business",
    cycle: "monthly",
    amountGbp: 360,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_BUSINESS_YEARLY: {
    envKey: "POLAR_PRODUCT_PLAN_BUSINESS_YEARLY",
    productId: "7a1d5445-92c5-4472-81a3-4820b8579854",
    kind: "plan",
    plan: "business",
    cycle: "yearly",
    amountGbp: 3600,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_BUSINESS_PRO_MONTHLY: {
    envKey: "POLAR_PRODUCT_PLAN_BUSINESS_PRO_MONTHLY",
    productId: "3a1e1699-59c0-4334-8be0-d4b08a1202d1",
    kind: "plan",
    plan: "business_pro",
    cycle: "monthly",
    amountGbp: 2850,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_BUSINESS_PRO_YEARLY: {
    envKey: "POLAR_PRODUCT_PLAN_BUSINESS_PRO_YEARLY",
    productId: "80bca014-b832-474e-bd3e-084a04453de0",
    kind: "plan",
    plan: "business_pro",
    cycle: "yearly",
    amountGbp: 28500,
    perSeat: false,
  },
  // 22 Dec 2026 (row 11 P8 AW-BILL, his product ids of 03:46): Business Premium and Business Max. Equal to server/rust/billx_core.rs PRODUCTS
  // and to the E256 price book. Max monthly is intact; the 3-month and 6-month periods follow his strict alternation (E256).
  POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY: {
    envKey: "POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY",
    productId: "44ba4f25-03ae-4993-b446-12a3ca855ea6",
    kind: "plan",
    plan: "business_premium",
    cycle: "monthly",
    amountGbp: 21000,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY: {
    envKey: "POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY",
    productId: "49dbf040-e3be-4b12-8ce8-e2dc2ad944e0",
    kind: "plan",
    plan: "business_premium",
    cycle: "yearly",
    amountGbp: 210000,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY: {
    envKey: "POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY",
    productId: "ed0708d6-9772-4991-9dce-8f76b01ea237",
    kind: "plan",
    plan: "business_max",
    cycle: "monthly",
    amountGbp: 125000,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH: {
    envKey: "POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH",
    productId: "5463349a-5ac6-4f41-8247-6fcba43b75c7",
    kind: "plan",
    plan: "business_max",
    cycle: "six_monthly",
    amountGbp: 562500,
    perSeat: false,
  },
  POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH: {
    envKey: "POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH",
    productId: "ca01ff21-45fb-4293-bbbc-0ad8026a9ae4",
    kind: "plan",
    plan: "business_max",
    cycle: "quarterly",
    amountGbp: 281250,
    perSeat: false,
  },
  // Personal plans were retired on 2 Nov 2026 (founder): only the Business ladder is sold.
  POLAR_PRODUCT_MOVEIN_1_5: {
    envKey: "POLAR_PRODUCT_MOVEIN_1_5",
    productId: "fdcdabc2-9e50-4e4b-91d4-45e4128ef829",
    kind: "movein",
    band: "1-5",
    amountGbp: 568,
    perSeat: false,
  },
  POLAR_PRODUCT_MOVEIN_6_15: {
    envKey: "POLAR_PRODUCT_MOVEIN_6_15",
    productId: "a9d1bec3-0d5f-4b9b-ae1c-993efde66da2",
    kind: "movein",
    band: "6-15",
    amountGbp: 1670,
    perSeat: false,
  },
  POLAR_PRODUCT_MOVEIN_16_29: {
    envKey: "POLAR_PRODUCT_MOVEIN_16_29",
    productId: "c7b502c5-ff75-4138-b34d-25d94878fe79",
    kind: "movein",
    band: "16-29",
    amountGbp: 2210,
    perSeat: false,
  },
  POLAR_PRODUCT_MOVEIN_30PLUS: {
    envKey: "POLAR_PRODUCT_MOVEIN_30PLUS",
    productId: "f3ff5002-b55f-45b5-b0b9-d80c1f33d3c8",
    kind: "movein",
    band: "30plus",
    amountGbp: 3350,
    perSeat: false,
  },
  POLAR_PRODUCT_PRIORITY_SUPPORT: {
    envKey: "POLAR_PRODUCT_PRIORITY_SUPPORT",
    productId: "8f6d7c8e-1722-421f-b28c-2a031f63731d",
    kind: "support",
    cycle: "monthly",
    amountGbp: 790,
    perSeat: false,
  },
};

export function configuredProduct(key: string): BillingProduct | null {
  const product = BILLING_PRODUCTS[key];
  if (!product) return null;
  const configuredId = process.env[product.envKey];
  if (configuredId && configuredId !== product.productId) return null;
  return product;
}

export function productById(productId: string): BillingProduct | null {
  for (const product of Object.values(BILLING_PRODUCTS)) {
    if (product.productId === productId) return product;
  }
  return null;
}
