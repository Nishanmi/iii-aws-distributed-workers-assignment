output "api_public_ip" {
  value = aws_instance.api.public_ip
}

output "api_private_ip" {
  value = aws_instance.api.private_ip
}

output "math_worker_private_ip" {
  value = aws_instance.math_worker.private_ip
}

output "caller_worker_private_ip" {
  value = aws_instance.caller_worker.private_ip
}

output "api_url" {
  value = "http://${aws_instance.api.public_ip}:3111/math/add-two-numbers"
}
