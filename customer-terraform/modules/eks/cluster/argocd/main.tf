# Write the shell script to a file using the local_file resource.
resource "local_file" "eks_argocd_script" {
  content         = <<-EOT
    #!/bin/bash
    set -e

    # Name of the secret in AWS Secrets Manager
    SECRET_NAME="argocd"

    # Check if required commands are available
    if ! command -v aws &> /dev/null; then
        echo "Error: AWS CLI is not installed." >&2
        exit 1
    fi

    if ! command -v jq &> /dev/null; then
        echo "Error: jq is not installed." >&2
        exit 1
    fi

    # Retrieve the secret value (assumed to be in JSON format)
    SECRET_VALUE=$(aws secretsmanager get-secret-value --secret-id "$SECRET_NAME" --query SecretString --output text --region ${var.region})

    if [ -z "$SECRET_VALUE" ]; then
        echo "Error: Secret value is empty." >&2
        exit 1
    fi

    echo "Fetched secret from AWS Secrets Manager."
    charts_repo_url=$(echo "$SECRET_VALUE" | jq -r '.charts_repo_url')
    argocd_repo_url=$(echo "$SECRET_VALUE" | jq -r '.argocd_repo_url')
    git_username=$(echo "$SECRET_VALUE" | jq -r '.git_username')
    git_token=$(echo "$SECRET_VALUE" | jq -r '.git_token')

    echo "Assuming role: ${var.role_arn}"
    ASSUME_ROLE_OUTPUT=$(aws sts assume-role --role-arn "${var.role_arn}" --role-session-name eks-argocd-session)

    export AWS_ACCESS_KEY_ID=$(echo "$ASSUME_ROLE_OUTPUT" | jq -r '.Credentials.AccessKeyId')
    export AWS_SECRET_ACCESS_KEY=$(echo "$ASSUME_ROLE_OUTPUT" | jq -r '.Credentials.SecretAccessKey')
    export AWS_SESSION_TOKEN=$(echo "$ASSUME_ROLE_OUTPUT" | jq -r '.Credentials.SessionToken')

    echo "Role assumed successfully."

    echo "Updating kubeconfig for EKS cluster '${var.cluster_name}' in region '${var.region}'"
    aws eks update-kubeconfig --name "${var.cluster_name}" --region "${var.region}"

    echo "Adding the ArgoCD Helm repository..."
    helm repo add argo https://argoproj.github.io/argo-helm
    helm repo update

    echo "Installing ArgoCD Helm release..."
    pwd

    helm upgrade --install argocd-crd ../../modules/eks/cluster/argocd/helm/crds/
    cd ../../modules/eks/cluster/argocd/helm/release && helm dependency build && helm upgrade --install argocd . --namespace argocd --create-namespace \
    --set repositories.charts_repo_url=$charts_repo_url \
    --set repositories.argocd_repo_url=$argocd_repo_url \
    --set repositories.argocd_repo_path=${var.app_of_apps_path} \
    --set repositories.git_username=$git_username \
    --set repositories.git_token=$git_token

    echo "ArgoCD has been installed successfully."
  EOT
  filename        = "${path.module}/eks_argocd_${var.region}_${var.cluster_name}.sh"
  file_permission = "0755" # make sure the script is executable
}

# Run the script with a null_resource and local-exec provisioner.
resource "null_resource" "run_eks_argocd_script" {
  count = var.argocd ? 1 : 0
  # Replace these with your actual values or variables
  provisioner "local-exec" {
    command = "bash ${local_file.eks_argocd_script.filename} ${var.role_arn} ${var.cluster_name} ${var.region}"
  }

  # Optional: trigger script execution if this file changes.
  triggers = {
    script_content = local_file.eks_argocd_script.content
  }
}
