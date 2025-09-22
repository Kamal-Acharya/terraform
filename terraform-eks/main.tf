#Provider Details
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.95.0"
    }
  }
  required_version = ">= 1.0"
}
#Define the region
provider "aws" {
  region = var.aws_region
}
# VPC with 2 public and 2 private subnets
#Here will make use of exsiting module available
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.0.0"
  name = "test-vpc"
  cidr = var.vpc_cidr

  azs             = ["${var.aws_region}a", "${var.aws_region}b"]
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnets = ["10.0.101.0/24", "10.0.102.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true

  tags = {
    Name = "test-vpc"
  }

  public_subnet_tags = {
    "kubernetes.io/role/elb"                  = "1"
    "kubernetes.io/cluster/test-eks" = "owned"
  }
}

#Section for EKS cluster with one managed Node group
#Here also make use of module of EKS  
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "20.37.2"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  enable_cluster_creator_admin_permissions = true

  # API server endpoint access
  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = false

  # Managed node group for EKS
  # Docs: https://registry.terraform.io/modules/terraform-aws-modules/eks/aws/latest/submodules/eks-managed-node-group
  eks_managed_node_groups = {
    sts-pool = {
      desired_size   = 1
      max_size       = 1
      min_size       = 1
      instance_types = ["c5.large"]
      subnet_ids     = module.vpc.private_subnets
    }
  }
}

resource "null_resource" "update_kubeconfig" {
  depends_on = [module.eks]
  provisioner "local-exec" {
    command = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
  }
}
