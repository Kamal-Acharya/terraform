variable "cluster_name" {
    description = "EKS cluster name"
    type = string
    default = "test-eks"
}
variable "cluster_version" {
    description = "EKS cluster version"
    type = string
    default = "1.32"
}