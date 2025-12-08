terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.0"
    }
  }
}

# ------------ AWS PROVIDER ------------

provider "aws" {
  region = var.aws_region
}

# ------------ VPC MODULE ------------

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "simple-vpc"
  cidr = "10.0.0.0/16"

  azs = [
    "${var.aws_region}a",
    "${var.aws_region}b",
  ]

  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnets = ["10.0.101.0/24", "10.0.102.0/24"]

  # Give private subnets internet access (for nodes to pull image, etc.)
  enable_nat_gateway = true
  single_nat_gateway = true

  # Recommended for EKS
  enable_dns_hostnames = true
  enable_dns_support   = true

  # Tags so EKS can use these subnets for LoadBalancers
  public_subnet_tags = {
    "kubernetes.io/cluster/simple-eks" = "shared"
    "kubernetes.io/role/elb"           = "1"
  }

  private_subnet_tags = {
    "kubernetes.io/cluster/simple-eks" = "shared"
    "kubernetes.io/role/internal-elb"  = "1"
  }
}

# ------------ EKS MODULE ------------

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = "simple-eks"
  cluster_version = "1.30"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # Managed node group
  eks_managed_node_groups = {
    workers = {
      min_size       = 1
      max_size       = 2
      desired_size   = 1
      instance_types = ["t3.small"]
    }
  }

  # API endpoint access
  cluster_endpoint_public_access       = true
  cluster_endpoint_private_access      = true
  cluster_endpoint_public_access_cidrs = ["0.0.0.0/0"]

  # Make the Terraform caller (your IAM user) an EKS admin
  enable_cluster_creator_admin_permissions = true

  # Good practice with this module version
  authentication_mode = "API_AND_CONFIG_MAP"
}

# ------------ KUBERNETES PROVIDER (USING EKS TOKEN) ------------

data "aws_eks_cluster_auth" "cluster" {
  name = module.eks.cluster_name
}

provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
  token                  = data.aws_eks_cluster_auth.cluster.token
}

# ------------ K8S DEPLOYMENT ------------

resource "kubernetes_deployment" "deployment" {
  depends_on = [module.eks]

  metadata {
    name = "simpletimeservice"
    labels = {
      app = "simpletimeservice"
    }
  }

  spec {
    replicas = 2

    selector {
      match_labels = {
        app = "simpletimeservice"
      }
    }

    template {
      metadata {
        labels = {
          app = "simpletimeservice"
        }
      }

      spec {
        container {
          name  = "simpletimeservice"
          image = "mamtesh2001/simpletimeservice:latest"

          port {
            container_port = 8080
          }
        }
      }
    }
  }
}

# ------------ K8S SERVICE (CREATES INTERNET-FACING NLB) ------------

resource "kubernetes_service" "service" {
  depends_on = [module.eks]

  metadata {
    name = "simpletimeservice-service"
    annotations = {
      "service.beta.kubernetes.io/aws-load-balancer-type"   = "nlb"
      "service.beta.kubernetes.io/aws-load-balancer-scheme" = "internet-facing"
    }
  }

  spec {
    type = "LoadBalancer"

    port {
      port        = 80
      target_port = 8080
    }

    selector = {
      app = "simpletimeservice"
    }
  }
}

# ------------ OUTPUTS ------------

output "eks_cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "k8s_service_hostname" {
  value = kubernetes_service.service.status[0].load_balancer[0].ingress[0].hostname
}
