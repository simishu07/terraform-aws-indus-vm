mock_provider "aws" {
  mock_data "aws_vpc" {
    defaults = {
      id = "vpc-00000000000000001"
    }
  }
  mock_data "aws_subnets" {
    defaults = {
      ids = ["subnet-00000000000000001"]
    }
  }
  mock_data "aws_ssm_parameter" {
    defaults = {
      value = "ami-00000000000000001"
    }
  }
}

variables {
  app_code            = "airtel-noc"
  environment         = "prod"
  size                = "S"
  region              = "ap-south-1"
  tenant              = "airtel"
  cost_center         = "CC-AIRTEL-NOC-01"
  owner_email         = "noc@industowers-demo.example"
  data_classification = "confidential"
  vpc_id              = "vpc-0123456789abcdef0"
  subnet_id           = "subnet-0123456789abcdef0"
  ami_id              = "ami-0123456789abcdef0"
}

run "compliant_prod_instance_maps_size_and_tags" {
  command = plan

  assert {
    condition     = aws_instance.this.instance_type == "t3.medium"
    error_message = "Size S must map to t3.medium."
  }

  assert {
    condition     = aws_instance.this.associate_public_ip_address == false
    error_message = "Public IP must default to false."
  }

  assert {
    condition     = aws_instance.this.root_block_device[0].encrypted == true
    error_message = "Root block device must be encrypted."
  }

  assert {
    condition     = aws_instance.this.tags["CostCenter"] == "CC-AIRTEL-NOC-01"
    error_message = "Mandatory CostCenter tag missing."
  }
}

run "size_m_maps_to_m6i_xlarge" {
  command = plan

  variables {
    size = "M"
  }

  assert {
    condition     = aws_instance.this.instance_type == "m6i.xlarge"
    error_message = "Size M must map to m6i.xlarge."
  }
}

run "invalid_app_code_rejected" {
  command = plan

  variables {
    app_code = "INVALID_CAPS"
  }

  expect_failures = [
    var.app_code,
  ]
}
