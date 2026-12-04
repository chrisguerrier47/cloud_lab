terraform {
required_providers {
oci = {
source = "oracle/oci"
}
}
}
provider "oci" {
config_file_profile = "DEFAULT"
}
variable "compartment_ocid" {}
data "oci_identity_availability_domains" "ads" {
compartment_id = var.compartment_ocid
}
data "oci_core_images" "ubuntu" {
compartment_id = var.compartment_ocid
operating_system = "Canonical Ubuntu"
operating_system_version = "22.04"
shape = "VM.Standard.E2.1.Micro"
sort_by = "TIMECREATED"
sort_order = "DESC"
}
resource "oci_core_vcn" "lab" {
compartment_id = var.compartment_ocid
cidr_blocks = ["10.0.0.0/16"]


display_name = "lab-vcn"
}
resource "oci_core_internet_gateway" "igw" {
compartment_id = var.compartment_ocid
vcn_id = oci_core_vcn.lab.id
display_name = "lab-igw"
}
resource "oci_core_route_table" "rt" {
compartment_id = var.compartment_ocid
vcn_id = oci_core_vcn.lab.id
display_name = "lab-rt"
route_rules {
destination = "0.0.0.0/0"
network_entity_id = oci_core_internet_gateway.igw.id
}
}
resource "oci_core_security_list" "sl" {
compartment_id = var.compartment_ocid
vcn_id = oci_core_vcn.lab.id
display_name = "lab-sl"
egress_security_rules {
destination = "0.0.0.0/0"
protocol = "all"
}
ingress_security_rules {
protocol = "6"
source = "0.0.0.0/0"
tcp_options {
min = 22
max = 22
}
}
ingress_security_rules {
protocol = "6"
source = "0.0.0.0/0"
tcp_options {
min = 80


max = 80
}
}
}
resource "oci_core_subnet" "public" {
compartment_id = var.compartment_ocid
vcn_id = oci_core_vcn.lab.id
cidr_block = "10.0.1.0/24"
route_table_id = oci_core_route_table.rt.id
security_list_ids = [oci_core_security_list.sl.id]
display_name = "lab-public"
}
resource "oci_core_instance" "web" {
compartment_id = var.compartment_ocid
availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
shape = "VM.Standard.E2.1.Micro"
display_name = "lab-web"
create_vnic_details {
subnet_id = oci_core_subnet.public.id
assign_public_ip = true
}
source_details {
source_type = "image"
source_id = data.oci_core_images.ubuntu.images[0].id
}
metadata = {
ssh_authorized_keys = file("~/.ssh/oci_lab.pub")
}
}
output "public_ip" {
value = oci_core_instance.web.public_ip
}