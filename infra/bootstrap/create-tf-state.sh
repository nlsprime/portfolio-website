#!/usr/bin/env bash
# One-time setup: creates the storage account that holds Terraform state.
# Terraform can't create its own state storage, so we do this once with the Azure CLI.
#
# Usage:
#   az login
#   az account set --subscription "<your-subscription-id>"
#   ./create-tf-state.sh
set -euo pipefail
 
LOCATION="${LOCATION:-uksouth}"                 # change to your nearest region
RG_NAME="${RG_NAME:-rg-portfolio-tfstate}"
CONTAINER="${CONTAINER:-tfstate}"
# Storage account names must be globally unique: 3-24 lowercase letters/numbers
SA_NAME="${SA_NAME:-stportfoliotf$RANDOM}"
 
echo "Creating resource group $RG_NAME in $LOCATION..."
az group create --name "$RG_NAME" --location "$LOCATION" --output none
 
echo "Creating storage account $SA_NAME..."
az storage account create \
  --name "$SA_NAME" \
  --resource-group "$RG_NAME" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  --output none
 
echo "Turning on blob versioning (lets you recover an old state file)..."
az storage account blob-service-properties update \
  --account-name "$SA_NAME" \
  --resource-group "$RG_NAME" \
  --enable-versioning true \
  --output none
 
echo "Giving you data access to the storage account (Terraform reads/writes state with your Entra ID login)..."
MY_ID=$(az ad signed-in-user show --query id --output tsv)
SA_ID=$(az storage account show --name "$SA_NAME" --resource-group "$RG_NAME" --query id --output tsv)
az role assignment create \
  --assignee-object-id "$MY_ID" \
  --assignee-principal-type User \
  --role "Storage Blob Data Contributor" \
  --scope "$SA_ID" \
  --output none
 
echo "Waiting 60 seconds for the role assignment to take effect..."
sleep 60
 
echo "Creating container $CONTAINER..."
az storage container create \
  --name "$CONTAINER" \
  --account-name "$SA_NAME" \
  --auth-mode login \
  --output none
 
echo
echo "Done. Put these values in infra/terraform/backend.hcl and your pipeline variables:"
echo "  resource_group_name  = \"$RG_NAME\""
echo "  storage_account_name = \"$SA_NAME\""
echo "  container_name       = \"$CONTAINER\""
echo "  key                  = \"portfolio.tfstate\""
