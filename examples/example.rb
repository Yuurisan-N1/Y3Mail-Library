require_relative "../ruby/lib/y3mail"

client = Y3Mail::Client.new(ENV.fetch("Y3MAIL_API_KEY"))
box = client.create_shaker("halo")
address = box["mailbox"]["address"]
puts "address: #{address}"
puts "waiting for OTP, send mail to that address"
puts "otp: #{client.wait_for_otp(address, timeout: 120, interval: 5)}"
