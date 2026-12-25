variable "region" {
  type    = string
  default = "us-west-2"
}
variable "project" {
  type    = string
  default = "blairpage-ats-outliers"
}
variable "neo4j_password" {
  type      = string
  sensitive = true
}
variable "app_image" {
  description = "ECR image URI for the app (built from docker/Dockerfile.app)"
  type        = string
}
variable "neo4j_image" {
  type    = string
  default = "neo4j:5-community"
}
