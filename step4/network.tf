# The VPC and subnets were created in your account by the USask AWS landing
# zone. Terraform only looks them up by their Name tag ("data" blocks). It
# never creates, changes or deletes them.

data "aws_vpc" "primary" {
  filter {
    name   = "tag:Name"
    values = ["Primary_VPC"]
  }
}

# Public subnets: their route table sends 0.0.0.0/0 to the internet gateway.
data "aws_subnet" "public_1a" {
  vpc_id = data.aws_vpc.primary.id
  filter {
    name   = "tag:Name"
    values = ["Public_Subnet_1A"]
  }
}

data "aws_subnet" "public_1b" {
  vpc_id = data.aws_vpc.primary.id
  filter {
    name   = "tag:Name"
    values = ["Public_Subnet_1B"]
  }
}

# Private subnet: no route to the internet.
data "aws_subnet" "private_1a" {
  vpc_id = data.aws_vpc.primary.id
  filter {
    name   = "tag:Name"
    values = ["Private_Subnet_1A"]
  }
}
