# main.tf

# 1. 创建两个 VPC (vpc1, vpc2)
resource "alicloud_vpc" "vpc" {
  for_each = local.vpcs
  vpc_name = each.key
  cidr_block = each.value.cidr_block
}

# 2. 创建一个安全组，用于允许 SSH (22端口)
resource "alicloud_security_group" "default" {
  for_each = alicloud_vpc.vpc # 遍历已创建的 VPC 资源

  vpc_id = each.value.id       # 👈 关键：将安全组绑定到当前迭代的 VPC ID
  name   = "${each.key}-ssh-sg" # 命名区分，例如 vpc1-ssh-sg, vpc2-ssh-sg
}

resource "alicloud_security_group_rule" "ssh_in" {
  for_each = alicloud_security_group.default # 遍历两个安全组

  type              = "ingress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "22/22"
  priority          = 1
  security_group_id = each.value.id
  cidr_ip           = "0.0.0.0/0"
}

# 3. 创建四个 VSwitch
resource "alicloud_vswitch" "vswitch" {
  for_each = local.vswitches_map #遍历swithch_map

  vpc_id   = alicloud_vpc.vpc[each.value.vpc_key].id # 关联到对应的 VPC
  cidr_block = each.value.cidr_block
  zone_id    = each.value.zone_id # 关联到 G/H 机房
  vswitch_name = "${each.value.vpc_key}-${each.value.name}"
}

# 4. 创建 ECS 实例 (抢占型)
# 使用 data source 获取一个可用的镜像ID和Instance Type
data "alicloud_instance_types" "ecs_type" {

  instance_type_family = "ecs.c6"
  cpu_core_count       = 2
  memory_size          = 4
}

data "alicloud_images" "ubuntu" {
  name_regex = "^ubuntu_20.*"
  most_recent = true
  owners = "system"
}

resource "alicloud_instance" "spot_instance" {
  for_each = alicloud_vswitch.vswitch #遍历vswitch

  # 获取该 VSwitch 对应的 VPC key (例如 "vpc1")
  # 必须从 local.vswitches_map 中反查出该 VSwitch 属于哪个 VPC
  # vpc_identifier = local.vswitches_map[each.key].vpc_key

  vswitch_id          = each.value.id
  # 假设 local.vswitches_map[each.key].vpc_key 值为 "vpc1" 或 "vpc2"
  security_groups     = [
    alicloud_security_group.default[local.vswitches_map[each.key].vpc_key].id
  ]
  

  # 1. 抢占型实例必须使用按量付费的计费方式
  instance_charge_type = "PostPaid" 

  # 2. 明确指定抢占策略：SpotWithAsPriceGo (随市场价格自动竞价)
  spot_strategy = "SpotAsPriceGo"
  
  # 实例配置
  instance_type = try(
    data.alicloud_instance_types.ecs_type.instance_types[1].id,
    "ecs.g8y.small" # 如果查询结果为空，则使用一个安全的、已知的备选规格
  )
  image_id            = "centos_stream_10_arm64_20G_alibase_20251031.vhd"
  instance_name       = "${each.key}-spot-ecs"
  system_disk_category       = "cloud_essd"
}

