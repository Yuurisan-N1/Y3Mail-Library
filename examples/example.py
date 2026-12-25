import os
from y3mail import Client

client = Client(os.environ["Y3MAIL_API_KEY"])
box = client.create_shaker("halo")
address = box["mailbox"]["address"]
print("address:", address)
print("waiting for OTP, send mail to that address")
print("otp:", client.wait_for_otp(address, timeout=120, interval=5))
