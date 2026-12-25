#!/usr/bin/env bash
# ============================================================================
# Azure CLI - Complete Environment Provisioning
#
# Purpose : Idempotent provisioning of Resource Group, VNet, NSG, VM,
#           Storage Account with full networking and security setup.
# Version : 1.1.0
# Targets : Azure CLI 2.87+
# Safety  : Idempotent. Check-before-create for all resources.
#
# Usage:
#   SSH_CIDR=203.0.113.4/32 ./01-azure-provision.sh   # provision, SSH from this range
#   ./01-azure-provision.sh                # provision, no inbound SSH rule
#   ./01-azure-provision.sh --cleanup      # delete everything
#
# Requirements:
#   - az CLI logged in (az login)
#   - SSH key at ~/.ssh/id_rsa.pub
#
# Sections:
#   1. Resource Group
#   2. VNet and Subnet
#   3. NSG and Rules
#   4. Public IP
#   5. Virtual Machine
#   6. Storage Account
#   7. Output Summary
# ============================================================================
set -euo pipefail

# -- Configuration -----------------------------------------------------------
RG="demo-rg"
LOCATION="eastus"
VNET="demo-vnet"
VNET_PREFIX="10.10.0.0/16"
SUBNET="app-subnet"
SUBNET_PREFIX="10.10.1.0/24"
NSG="app-nsg"
VM_NAME="app-vm-01"
VM_SIZE="Standard_B2s"
VM_IMAGE="Canonical:ubuntu-24_04-lts:server:latest"
ADMIN_USER="azureuser"
SSH_KEY="$HOME/.ssh/id_rsa.pub"
STORAGE_ACCOUNT="demostorage$(openssl rand -hex 4)"
PIP_NAME="app-pip"
SSH_CIDR="${SSH_CIDR:-}"          # source range allowed to reach port 22; empty = no rule
# ----------------------------------------------------------------------------

log()     { echo "[$(date -u +%H:%M:%S)] $*"; }

# az show commands exit with 3 for "not found"; any other failure must stop the script.
res_ok() {
  local rc=0
  az resource show -g "$RG" --resource-type "$1" -n "$2" >/dev/null 2>&1 || rc=$?
  case "$rc" in
    0) return 0 ;;
    3) return 1 ;;
    *) log "ERROR: checking $1/$2 failed (exit $rc)" >&2; exit "$rc" ;;
  esac
}

cleanup() {
  log "Cleanup: deleting resource group $RG..."
  az group delete --name "$RG" --yes --no-wait
  log "Deletion initiated (async). Monitor: az group show -n $RG"
}

if [[ "${1:-}" == "--cleanup" ]]; then
  cleanup
  exit 0
fi

# -- Section 1: Resource Group -----------------------------------------------
RG_EXISTS=$(az group exists --name "$RG")
if [[ "$RG_EXISTS" == "false" ]]; then
  log "Creating resource group: $RG in $LOCATION"
  az group create --name "$RG" --location "$LOCATION" \
    --tags env=demo provisioned-by=az-script
else
  log "Resource group $RG already exists -- skipping"
fi

# -- Section 2: VNet and Subnet ----------------------------------------------
if ! res_ok "Microsoft.Network/virtualNetworks" "$VNET"; then
  log "Creating VNet: $VNET ($VNET_PREFIX)"
  az network vnet create \
    --resource-group "$RG" \
    --name "$VNET" \
    --address-prefix "$VNET_PREFIX" \
    --subnet-name "$SUBNET" \
    --subnet-prefix "$SUBNET_PREFIX"
else
  log "VNet $VNET already exists -- skipping"
fi

# -- Section 3: NSG and Rules ------------------------------------------------
if ! res_ok "Microsoft.Network/networkSecurityGroups" "$NSG"; then
  log "Creating NSG: $NSG"
  az network nsg create --resource-group "$RG" --name "$NSG"

  log "Adding NSG rules"
  if [[ -n "$SSH_CIDR" ]]; then
    az network nsg rule create \
      --resource-group "$RG" --nsg-name "$NSG" \
      --name AllowSSH --priority 100 \
      --protocol Tcp --direction Inbound \
      --source-address-prefixes "$SSH_CIDR" \
      --destination-port-ranges 22 --access Allow
  else
    log "SSH_CIDR not set -- no inbound SSH rule"
  fi

  az network nsg rule create \
    --resource-group "$RG" --nsg-name "$NSG" \
    --name AllowHTTP --priority 110 \
    --protocol Tcp --direction Inbound \
    --source-address-prefixes '*' \
    --destination-port-ranges 80 443 --access Allow

  az network vnet subnet update \
    --resource-group "$RG" --vnet-name "$VNET" --name "$SUBNET" \
    --network-security-group "$NSG"
else
  log "NSG $NSG already exists -- skipping"
fi

# -- Section 4: Public IP ----------------------------------------------------
if ! res_ok "Microsoft.Network/publicIPAddresses" "$PIP_NAME"; then
  log "Creating Public IP: $PIP_NAME"
  az network public-ip create \
    --resource-group "$RG" --name "$PIP_NAME" \
    --allocation-method Static --sku Standard
fi

# -- Section 5: Virtual Machine -----------------------------------------------
if ! res_ok "Microsoft.Compute/virtualMachines" "$VM_NAME"; then
  log "Creating VM: $VM_NAME ($VM_SIZE)"
  az vm create \
    --resource-group "$RG" \
    --name "$VM_NAME" \
    --image "$VM_IMAGE" \
    --size "$VM_SIZE" \
    --admin-username "$ADMIN_USER" \
    --ssh-key-values "$SSH_KEY" \
    --vnet-name "$VNET" \
    --subnet "$SUBNET" \
    --nsg "$NSG" \
    --public-ip-address "$PIP_NAME" \
    --tags env=demo role=app
else
  log "VM $VM_NAME already exists -- skipping"
fi

# -- Section 6: Storage Account -----------------------------------------------
EXISTING_SA=$(az storage account list \
  --resource-group "$RG" \
  --query "[?tags.env=='demo'] | [0].name" \
  --output tsv)

if [[ -z "$EXISTING_SA" ]]; then
  log "Creating storage account: $STORAGE_ACCOUNT"
  az storage account create \
    --name "$STORAGE_ACCOUNT" \
    --resource-group "$RG" \
    --location "$LOCATION" \
    --sku Standard_LRS \
    --kind StorageV2 \
    --allow-blob-public-access false \
    --tags env=demo
else
  STORAGE_ACCOUNT="$EXISTING_SA"
  log "Storage account $STORAGE_ACCOUNT already exists -- skipping"
fi

# -- Section 7: Output Summary ------------------------------------------------
PUBLIC_IP=$(az network public-ip show \
  --resource-group "$RG" --name "$PIP_NAME" \
  --query ipAddress --output tsv)

log "=========================================="
log "Provisioning complete!"
log "  Resource Group:   $RG"
log "  VM Public IP:     $PUBLIC_IP"
log "  SSH:              ssh $ADMIN_USER@$PUBLIC_IP"
log "  Storage Account:  $STORAGE_ACCOUNT"
log "  Cleanup:          $0 --cleanup"
log "=========================================="
