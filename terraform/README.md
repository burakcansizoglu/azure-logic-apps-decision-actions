# Provision the Automation environment with Terraform

This example manages the Azure Logic Apps Automation preview environment. Azure Resource Manager calls this resource an Automation project. Use a disposable resource group and a supported region. Ask the subscription administrator to register Microsoft.Logic if required. The Terraform provider skips automatic registration.

Run the local checks below from this folder. Initialization installs the provider. Validation checks the configuration and has no Azure deployment step.

```bash
terraform fmt -check
terraform init -backend=false
terraform validate
```

In the Automation portal, create an app in the new environment. Import the lab's `manifest.json` through the template gallery, configure any environment-specific parameters and connections, and run a draft test. The template describes the workflow. It does not carry a complete Azure environment or reusable credentials.

Review the environment's resources before cleanup. Delete the lab app first, then remove the Terraform-managed environment. Keep the dedicated resource group cleanup separate because the example accepts an existing group's ARM ID. The article's lab created the environment through the documented ARM API. Terraform covers the same resource type and was validated locally, without a Terraform plan or apply against Azure.

[Azure Automation projects resource schema](https://learn.microsoft.com/en-us/azure/templates/microsoft.logic/2026-04-01-preview/automationprojects) · [Logic Apps Automation workflow templates](https://auto.azure.com/docs/guides/templates/)
