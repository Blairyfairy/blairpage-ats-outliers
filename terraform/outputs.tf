output "dashboard_url" {
  value = "http://${aws_lb.this.dns_name}/web/"
}
output "cluster_name" {
  value = aws_ecs_cluster.this.name
}
output "neo4j_bolt_uri" {
  value = "bolt://neo4j.${var.project}.local:7687"
}
output "efs_id" {
  value = aws_efs_file_system.neo4j.id
}
