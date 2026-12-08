type WebpayEnvironment = {
  WEBPAY_ENVIRONMENT?: string;
};

const apiPath = "/rswebpaytransaction/api/webpay/v1.2/transactions";

export function webpayTransactionsEndpoint(env: WebpayEnvironment): string {
  const host = env.WEBPAY_ENVIRONMENT === "production"
    ? "webpay3g.transbank.cl"
    : "webpay3gint.transbank.cl";

  return `https://${host}${apiPath}`;
}
