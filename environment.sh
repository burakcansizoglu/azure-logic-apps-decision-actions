#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo 'Usage: bash environment.sh <preflight|create|read|update|reset|list|delete> <subscription-id> <lab-suffix> [region]' >&2
  echo 'Example suffix: 8 randomized lowercase hex characters. Use a disposable Azure subscription.' >&2
  exit 2
}

[[ $# -ge 3 && $# -le 4 ]] || usage
action=$1
subscription=$2
suffix=$3
region=${4:-westeurope}
[[ $subscription =~ ^[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}$ ]] || usage
[[ $suffix =~ ^[a-f0-9]{8}$ && $region =~ ^[a-z][a-z0-9]+$ ]] || usage

group="rg-nx-decision-$suffix"
project="nx-decision-$suffix"
marker='nextrazen-choice-lab'
version='2026-04-01-preview'
id="/subscriptions/$subscription/resourceGroups/$group/providers/Microsoft.Logic/automationProjects/$project"
uri="https://management.azure.com$id?api-version=$version"
description='Synthetic support ticket routing draft lab'
updated_description='Synthetic support ticket routing draft lab, metadata updated'

az_for_lab() {
  az "$@" --subscription "$subscription" --only-show-errors
}

group_exists() {
  az_for_lab group exists --name "$group" --output tsv
}

assert_owned_group() {
  if [[ $(az_for_lab group show --name "$group" --query tags.nextrazen_lab --output tsv) != "$marker" ]]; then
    echo "Ownership tag missing on $group" >&2
    exit 3
  fi
}

read_project() {
  az_for_lab rest --method get --url "$uri" \
    --query '{name:name,location:location,state:properties.provisioningState,description:properties.description,identityType:identity.type}'
}

preflight() {
  [[ $(az_for_lab account show --query state --output tsv) == Enabled ]] || { echo 'Subscription is not enabled' >&2; return 3; }
  project_provider=$(az_for_lab provider show --namespace Microsoft.Logic --query registrationState --output tsv)
  app_provider=$(az_for_lab provider show --namespace Microsoft.App --query registrationState --output tsv)
  printf 'Microsoft.Logic registration: %s\nMicrosoft.App registration: %s\n' "$project_provider" "$app_provider"
  [[ $project_provider == Registered ]] || {
    echo 'Microsoft.Logic must be registered. Confirm preview and subscription access with your administrator.' >&2
    return 3
  }
}

case "$action" in
  preflight)
    preflight
    ;;
  create)
    preflight
    if [[ $(group_exists) != false ]]; then
      echo "Resource group already exists: $group" >&2
      exit 3
    fi
    az_for_lab group create --name "$group" --location "$region" --tags "nextrazen_lab=$marker" --output none
    body=$(jq -n --arg region "$region" --arg desc "$description" --arg marker "$marker" \
      '{location:$region, tags:{nextrazen_lab:$marker}, properties:{description:$desc}}')
    az_for_lab rest --method put --url "$uri" --body "$body" --output none
    az_for_lab resource wait --ids "$id" --api-version "$version" --interval 5 --timeout 180 \
      --custom "properties.provisioningState == 'Succeeded'"
    read_project
    ;;
  read)
    assert_owned_group
    read_project
    ;;
  update|reset)
    assert_owned_group
    new_description=$updated_description
    [[ $action != reset ]] || new_description=$description
    body=$(jq -n --arg desc "$new_description" '{properties:{description:$desc}}')
    az_for_lab rest --method patch --url "$uri" --body "$body" --output none
    read_project
    ;;
  list)
    assert_owned_group
    az_for_lab resource list --resource-group "$group" --query '[].{name:name,type:type,location:location}'
    ;;
  delete)
    exists=$(group_exists)
    if [[ $exists == true ]]; then
      assert_owned_group
      az_for_lab resource list --resource-group "$group" --query '[].{name:name,type:type,location:location}'
      az_for_lab group delete --name "$group" --yes --no-wait
      az_for_lab group wait --name "$group" --deleted --interval 5 --timeout 600
    elif [[ $exists != false ]]; then
      echo 'Could not verify resource group state' >&2
      exit 3
    fi
    [[ $(group_exists) == false ]]
    echo "Verified lab resource group absent: $group"
    ;;
  *) usage ;;
esac
