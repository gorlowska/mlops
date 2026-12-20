# s3.tf

# uses default provider configuration
resource "aws_s3_bucket" "my_bucket" {
  bucket = "lab10-east-844468955316"
  tags = {
    Name = "my-bucket"
  }
}

# alias provider specified, it will use its configuration
resource "aws_s3_bucket" "my_bucket_us_west_2" {
  bucket   = "lab10-west-844468955316"
  provider = aws.us_west_2
  tags = {
    Name = "my-bucket"
  }
}
