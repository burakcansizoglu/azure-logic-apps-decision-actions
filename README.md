# Route synthetic tickets with Azure Logic Apps Decision actions

This lab asks one Azure Logic Apps Automation **Choice** action to propose a support queue. The workflow runs in Azure. The inputs are eight synthetic messages, and the evaluation script runs offline on the exported labels and confidence scores. No real tickets, queue connection, model deployment or agent tools are required.

![A synthetic ticket goes to Choice. The workflow can route the result or send it to human review.](architecture.png)

[Read the Nextrazen article](https://www.nextrazen.com/blog/azure-logic-apps-decision-actions) for observed results, run history and cost examples.

## Before you start

Use a disposable subscription that has Logic Apps Automation public preview access. Confirm the region and remaining free grant in the Automation portal. Decision actions were announced in public preview on 17 November 2026. A listed environment region does not establish where the managed model processes an input. Run this exercise with synthetic text. [Microsoft announcement](https://azure.microsoft.com/en-us/updates?id=580539) · [Microsoft pricing](https://azure.microsoft.com/en-us/pricing/details/logic-apps/)

## Set up the environment

Use the [Logic Apps Automation portal](https://auto.azure.com/) to create a disposable environment in its own new resource group, then create an app. Wait for the app to become ready. From an environment in the Azure portal, use **Open in Automation Portal** to carry the organization context into the designer. Use the same signed-in work or school identity to create the app and operate its workflow. The portal environment maps to `Microsoft.Logic/automationProjects` in Azure Resource Manager. Sweden Central accepted this lab on 19 December 2026. Verify that your subscription is eligible for the region you choose. [Environment setup](https://auto.azure.com/docs/getting-started/setup/)

For a CLI alternative to create, inspect and clean up the environment, install Azure CLI and `jq` and run the script below. It checks Microsoft.Logic registration and never registers providers for you. It creates a new, tagged resource group for this lab, then creates the environment using ARM. The app and workflow steps still take place in the browser.

```bash
subscription='<your-disposable-subscription-id>'
suffix=$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')
bash environment.sh preflight "$subscription" "$suffix" swedencentral
bash environment.sh create "$subscription" "$suffix" swedencentral
bash environment.sh read "$subscription" "$suffix"
```

If project provisioning fails after creating the group, check `list`, then run `delete` against the same subscription and suffix. Use `update` to change the environment description and `reset` to restore it. Both commands immediately read back the description. [ARM API reference](https://learn.microsoft.com/en-us/rest/api/logic/automation-projects/create-or-update?view=rest-logic-2026-04-01-preview)

## Create and test the draft

To start from the included template, open the template gallery in your app, use **Import from JSON** and choose `manifest.json`. Select the imported template and give the workflow a name. Inspect the trigger, Choice action and Response in the canvas before running a draft test. [Template import documentation](https://auto.azure.com/docs/guides/templates/#import-a-template)

If the gallery is unavailable, create the same draft in the designer:

1. In the app, create a workflow named `classify-synthetic-ticket`.
2. Select **When an HTTP request is received** as the trigger. Add a request schema with string fields `id` and `message`.
3. Add **AI and agents → Choice**. Set **State** to the trigger's `message` and use this question: “Which single team should own this support request? Pick Needs review if the request is unclear or spans several teams.” Add **Billing**, **Account access**, **Technical support** and **Needs review** as the choices.
4. Feed the selected option and confidence into a **Response** action, or read them directly on the Choice action in Monitoring. For reiteration, edit the question in the draft and run a fresh test.
5. In **Test draft**, submit a fixture like the one below. Open the **Choice** action's output in Monitoring. Record the selected option and confidence. Repeat for the eight fixtures using each `id` and `message`; the `expected` field is the answer key and should stay local. Keep the workflow in Draft for this exercise. [Workflow quickstart](https://learn.microsoft.com/en-us/azure/logic-apps/automation/quickstart-create-dynamic-automation-workflows)

Leave **Run with test data** enabled. It supplies the synthetic trigger input. The manifest has an empty `mocks` object, so Choice runs and returns its model token usage. Verify that the response ID matches the fixture and read the Choice output before counting the run.

```json
{
  "id": "invoice-twice",
  "message": "My last invoice has two monthly charges for the same plan and date. Could someone check the extra charge?"
}
```

## Compare thresholds

Normalize the recorded confidence to the interval from 0 to 1 if your action output uses a different scale. Store one `id`, `choice` and numeric `confidence` for each fixture in a local `lab-results.json` file. No request URLs or resource IDs are needed. Then evaluate several thresholds offline with Python 3.

```bash
python3 evaluate.py lab-results.json --threshold 0.6 0.8 0.9
```

The evaluator counts an automatic route only when the confidence meets the cutoff and the option is one of the three support teams. A direct `Needs review` classification always goes to review. A low-confidence team result also goes to review. Count mistaken automatic routes separately from review workload. Eight cases are enough to check branch behavior and identify surprises. Use a much larger labeled set to calibrate a production threshold.

## Clean up

Delete the lab app and environment from the portal, then delete the test resource group in Azure Portal. If you created the tagged group with the CLI alternative, this command deletes the group and waits until Azure reports it absent:

```bash
bash environment.sh delete "$subscription" "$suffix"
```

Keep the synthetic fixtures and a redacted result table for later comparisons.

The template's action shape follows the [MIT-licensed Microsoft Choice example](https://github.com/Azure/ProjectAutoTemplates/tree/main/templates/route-support-tickets-to-the-right-team-using-the-decision-model-and-choice-action). This lab supplies its own schema, support boundaries, question, fixtures and response.
