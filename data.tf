# data.tf

# 获取华北 2 区所有可用区信息
data "alicloud_zones" "default"{
  # 过滤出包含 G 或 H 的可用区（zone_id 往往以 region_id-zoneletter 命名）
  available_instance_type = "ecs.g8a.large"
  available_disk_category     = "cloud_efficiency"
  available_resource_creation = "VSwitch"
}


# 从数据源中选择 G 和 H 机房的 ID
locals {
  # 1. 筛选出 ID 以 "-g" 结尾的可用区
  zone_g_filtered = [
    for zone in data.alicloud_zones.default.zones : zone.id
    if endswith(zone.id, "-f")
  ]

  # 2. 筛选出 ID 以 "-h" 结尾的可用区
  zone_h_filtered = [
    for zone in data.alicloud_zones.default.zones : zone.id
    if endswith(zone.id, "-l")
  ]

  # 3. 使用 one() 函数从筛选出的列表中安全地获取唯一的 Zone ID
  #    如果列表中有 0 个或多于 1 个元素，Terraform 就会报错，确保了配置的明确性。
  zone_g_id = one(local.zone_g_filtered)
  zone_h_id = one(local.zone_h_filtered)
}


#检查是否正确输出了可用区
output "selected_zone_g" {
  value = local.zone_g_id
}

output "selected_zone_h" {
  value = local.zone_h_id
}

# 定义两个 VPC 的名称和 CIDR
locals {
  vpcs = {
    vpc1 = { cidr_block = "10.1.0.0/16" }
    vpc2 = { cidr_block = "10.2.0.0/16" }
  }
  
  # 定义交换机的结构：key = VpcName-SwName
  vswitches_map = {
    "vpc1-sw1" = { vpc_key = "vpc1", zone_id = local.zone_g_id, cidr_block = "10.1.1.0/24", name = "sw1" }
    "vpc1-sw2" = { vpc_key = "vpc1", zone_id = local.zone_h_id, cidr_block = "10.1.2.0/24", name = "sw2" }
    "vpc2-sw1" = { vpc_key = "vpc2", zone_id = local.zone_g_id, cidr_block = "10.2.1.0/24", name = "sw1" }
    "vpc2-sw2" = { vpc_key = "vpc2", zone_id = local.zone_h_id, cidr_block = "10.2.2.0/24", name = "sw2" }
  }
}
