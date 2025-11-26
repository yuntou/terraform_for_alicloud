# provider.tf

terraform {
  required_providers {
    alicloud = {
      source  = "aliyun/alicloud"
      version = "~> 1.200.0"
    }
  }
}

# 显式地从环境变量中读取 Access Key 和 Secret Key
provider "alicloud" {
  region     = "cn-beijing"
#  access_key = one("ALICLOUD_ACCESS_KEY") 
#  secret_key = one("ALICLOUD_SECRET_KEY") 
}
