resource "aws_instance" "api" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.api_sg.id]
  key_name                    = var.key_name
  associate_public_ip_address = true

  tags = {
    Name = "iii-api-vm"
    Role = "api-engine-http"
  }
}

resource "aws_instance" "math_worker" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private.id
  vpc_security_group_ids      = [aws_security_group.worker_sg.id]
  key_name                    = var.key_name
  associate_public_ip_address = false

  tags = {
    Name = "iii-math-worker-vm"
    Role = "math-worker"
  }
}

resource "aws_instance" "caller_worker" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private.id
  vpc_security_group_ids      = [aws_security_group.worker_sg.id]
  key_name                    = var.key_name
  associate_public_ip_address = false

  tags = {
    Name = "iii-caller-worker-vm"
    Role = "caller-worker"
  }
}
