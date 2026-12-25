const { Client } = require("../javascript");

(async () => {
  const client = new Client(process.env.Y3MAIL_API_KEY);
  const box = await client.createShaker("halo");
  const address = box.mailbox.address;
  console.log("address:", address);
  console.log("waiting for OTP, send mail to that address");
  console.log("otp:", await client.waitForOtp(address, 120000, 5000));
})();
