# Dreamhouse Lightning Web Components Sample Application

[![CI Workflow](https://github.com/trailheadapps/dreamhouse-lwc/workflows/CI/badge.svg)](https://github.com/trailheadapps/dreamhouse-lwc/actions?query=workflow%3ACI) [![Packaging Workflow](https://github.com/trailheadapps/dreamhouse-lwc/workflows/Packaging/badge.svg)](https://github.com/trailheadapps/dreamhouse-lwc/actions?query=workflow%3APackaging) [![codecov](https://codecov.io/gh/trailheadapps/dreamhouse-lwc/branch/main/graph/badge.svg)](https://codecov.io/gh/trailheadapps/dreamhouse-lwc)

> [!IMPORTANT]
> This is the modern Lightning Web Components version of the Dreamhouse sample application. If you are looking for the legacy Aura version, click [here](https://github.com/trailheadapps/dreamhouse-sfdx).

![dreamhouse-logo](dreamhouse-logo.png)

Dreamhouse is a sample application that demonstrates the unique value proposition of the Salesforce platform for building Employee Productivity and Customer Engagement apps.

This repository also serves as a **reference implementation for Second-Generation Managed Packages (2GP) with Permission Set Licenses (PSLs) and Custom Permissions**, so partners can see how to build, guard, and provision modular features using recommended architectural patterns.

---

## 2GP + PSL Reference (Feature Tiers)

The app is structured as a **Managed 2GP** with a **linked namespace** and three feature tiers driven by **Permission Set Licenses (PSLs)** and **Custom Permissions**.

### Package structure

- **Namespace:** `dreamhouse`
- **Package:** `DreamhouseLWC` (single package directory under `force-app`)
- **Scratch org:** Enable `PartnerLicensingPlatform` in `config/project-scratch-def.json` for PSL support

### Feature tiers

| Tier | PSL (metadata / `sf license provision --license`) | What's included |
|------|------------------------------------------------------|-----------------|
| **Starter** | `base` | View Properties (list, Property Explorer, Property Finder). Read-only. Custom permission: `ViewProperties`. |
| **Premium** | `premium` | Everything in Starter + **Property Map** component. Custom permission: `ViewPropertyMap`. |
| **Manage Properties** | `full` | View Brokers, edit Properties and Brokers, run **Create Property** flow. Custom permission: `ManageProperties`. |

The PSL definitions grant the custom permissions; on install/assign, the user gets those permissions (no separate permission sets). **Custom permissions:** `ViewProperties`, `ViewPropertyMap`, `ManageProperties` (see `force-app/main/default/customPermissions/`).

### Gated features and where to find the gating

Each tier is enforced in code and metadata so that UI and logic only run when the user has the right PSL (and thus the corresponding custom permission). Use this as a reference when implementing your own PSL-based gating.

| Gated feature | What’s gated | Where to look in the code |
|---------------|--------------|----------------------------|
| **Property list / Explorer / Finder** | Paged property list and pictures (API) | **Apex:** `force-app/main/default/classes/PropertyController.cls` — `getPagedPropertyList()` and `getPictures()` return empty/null unless the user has the `ViewProperties` custom permission. Uses `FeatureManagement.checkPermission('dreamhouse__ViewProperties')`. |
| **Property Map (Premium)** | Visibility of the map component | **LWC:** `force-app/main/default/lwc/propertyMap/propertyMap.js` — imports `@salesforce/customPermission/ViewPropertyMap`. The getter `isPremium` is true only when the user has that permission. `propertyMap.html` uses `lwc:if={isPremium}` to show the map or the “Premium feature” message. |
| **Create Property flow** | Whether the flow runs or shows “No Access” | **Flow:** `force-app/main/default/flows/Create_property.flow-meta.xml` — first element is the **Check_Manage_Properties** decision. The formula `user_has_manage_properties` is `$Permission.dreamhouse__ManageProperties`. If false, the flow goes to the **no_access** screen; if true, it continues to the **new_property** screen. |
| **Sample Data Import** | Visibility of the import card and execution of import | **LWC:** `force-app/main/default/lwc/sampleDataImporter/sampleDataImporter.js` — imports `@salesforce/customPermission/ManageProperties`; getter `canManageProperties` and `lwc:if={canManageProperties}` hide the card unless the user has the permission. **Apex:** `SampleDataController.importSampleData()` throws unless `FeatureManagement.checkPermission('dreamhouse__ManageProperties')`. |

**Patterns used:**

- **Apex:** `FeatureManagement.checkPermission(customPermissionApiName)` (or `FeatureManagement.checkPackageBooleanValue()` for package-level feature flags). See `PropertyController.hasPermission()` and the gates at the start of `getPagedPropertyList()` and `getPictures()`.
- **LWC:** `@salesforce/customPermission/namespace__PermissionName` to get a static boolean; use it in a getter and `lwc:if` in the template. For standard user permissions, use `@salesforce/userPermission` instead.
- **Flow:** Use a formula resource with `$Permission.namespace__PermissionName`, then a decision at flow start that routes to an “no access” screen or the main flow.

### Unlocking features in a scratch org (sf license provision)

To unlock the app's PSL-based features in a scratch org (e.g. for development or CI), use **`sf license provision`**. It sets the **quantity of seats** for a given Permission Set License in the target org. The PSL then grants the custom permissions defined in the package.

**Usage (summary):** `sf license provision -o <target-org> [-n namespace] [-l license] [-q quantity] [-s start-date] [-e end-date] [-f definition-file]`

| Flag | Description |
|------|-------------|
| `-o`, `--target-org` | (Required) Scratch org username or alias. |
| `-n`, `--namespace` | Package namespace that owns the PSL (this repo: `dreamhouse`). |
| `-l`, `--license` | Permission Set License name for the package PSL (this repo: `base`, `premium`, or `full`, matching `permissionSetLicenseDefinitions/*.permissionSetLicenseDefinition-meta.xml`). |
| `-q`, `--quantity` | Number of licenses to provision. |
| `-s`, `--start-date` | `YYYY-MM-DD` (optional; defaults to today). |
| `-e`, `--end-date` | `YYYY-MM-DD` (optional; default is no expiration). |
| `-f`, `--definition-file` | JSON file to provision **multiple** PSLs in one command (instead of `-n`/`-l`/`-q` per PSL). |

`--license` must match how the CLI resolves the PSL for your namespace. For this package, use the same short names as the PSL definition files (`base`, `premium`, `full` — not the human-readable `<label>` in metadata, e.g. “DreamHouse Base Access”).

| Tier | Value for `--license` |
|------|------------------------|
| Starter | `base` |
| Premium | `premium` |
| Manage Properties | `full` |

1. **Create and deploy** the scratch org (see [Installing Dreamhouse using a Scratch Org](#installing-dreamhouse-using-a-scratch-org)).
2. **Provision the PSL** for the tier you want (replace the org alias if it is not `dreamhouse`):

   **Starter (view Properties only):**
   ```bash
   sf license provision --target-org dreamhouse --namespace dreamhouse --license base --quantity 1
   ```

   **Premium (add Property Map):**
   ```bash
   sf license provision --target-org dreamhouse --namespace dreamhouse --license premium --quantity 1
   ```

   **Manage Properties (Brokers, edit, Create Property flow):**
   ```bash
   sf license provision --target-org dreamhouse --namespace dreamhouse --license full --quantity 1
   ```

   Optional dates (example):
   ```bash
   sf license provision -o dreamhouse -n dreamhouse -l full -q 1 -s 2026-03-30 -e 2027-03-30
   ```

   **Multiple PSLs in one call** (paths and file format per your CLI docs):
   ```bash
   sf license provision --target-org dreamhouse --definition-file path/to/provisionPSLs.json
   ```

3. Assign the provisioned license to users in Setup if required by your org, then re-login or refresh; the UI and flows reflect the tier.

### CI/CD and PSLs

A base CI script is in `scripts/ci.sh`. It creates a scratch org, deploys source, and optionally runs tests. Integrate **`sf license provision`** after deploy so the scratch org has the desired PSL seats before tests or package version work. See the script comments and the table above for which `--license` value to use per tier.

---

<div>
    <img src="https://res.cloudinary.com/hy4kyit2a/f_auto,fl_lossy,q_70,w_50/learn/projects/quick-start-dreamhouse-sample-app/17d9a9454cb84973b3adfe25e9f12b01_badge.png" align="left" alt="Trailhead Badge"/>
    Learn more about this app by completing the <a href="https://trailhead.salesforce.com/en/content/learn/projects/quick-start-dreamhouse-sample-app">Quick Start: Explore the Dreamhouse Sample App</a> Trailhead project or by watching this <a href="https://www.youtube.com/watch?v=UvUDi8acq2w&list=PLgIMQe2PKPSJcuCwM61dEc4jFG_jHqV2t&index=4">short presentation video</a>.
    <br/>
    <br/>
    <br/>
</div>

> This sample application is designed to run on Salesforce Platform. If you want to experience Lightning Web Components on any platform, please visit https://lwc.dev, and try out our Lightning Web Components sample application [LWC Recipes OSS](https://github.com/trailheadapps/lwc-recipes-oss).

## Table of contents

- [Installing Dreamhouse Using a Scratch Org](#installing-dreamhouse-using-a-scratch-org): This is the recommended installation option. Use this option if you are a developer who wants to experience the app and the code.

- [Installing Dreamhouse Using an Unlocked Package](#installing-dreamhouse-using-an-unlocked-package): This option allows anybody to experience the sample app without installing a local development environment.

- [Installing Dreamhouse using a Developer Edition Org or a Trailhead Playground](#installing-dreamhouse-using-a-developer-edition-org-or-a-trailhead-playground): Useful when tackling Trailhead Badges or if you want the app deployed to a more permanent environment than a Scratch org.

- [Note on Sample Data Import](#note-on-sample-data-import)

- [Optional installation instructions](#optional-installation-instructions)

- [Code tours](#code-tours)

## Installing Dreamhouse using a Scratch Org

1. Set up your environment. Follow the steps in the [Quick Start: Lightning Web Components](https://trailhead.salesforce.com/content/learn/projects/quick-start-lightning-web-components/) Trailhead project. The steps include:
    - Enable Dev Hub in your Trailhead Playground
    - Install Salesforce CLI
    - Install Visual Studio Code
    - Install the Visual Studio Code Salesforce extensions, including the Lightning Web Components extension

1. If you haven't already done so, authorize your hub org and provide it with an alias (**myhuborg** in the command below):

    ```
    sf org login web -d -a myhuborg
    ```

1. Clone this repository:

    ```
    git clone https://github.com/trailheadapps/dreamhouse-lwc
    cd dreamhouse-lwc
    ```

1. Create a scratch org and provide it with an alias (**dreamhouse** in the command below):

    ```
    sf org create scratch -d -f config/project-scratch-def.json -a dreamhouse
    ```

1. Push the app to your scratch org:

    ```
    sf project deploy start
    ```

1. Assign the **dreamhouse** permission set to the default user (full access, no PSL), or use [`sf license provision`](#unlocking-features-in-a-scratch-org-sf-license-provision) to provision PSL-based tiers (Starter, Premium, Manage Properties):

    ```
    sf org assign permset -n dreamhouse
    ```

1. (Optional) Assign the `Walkthroughs` permission set to the default user.

    > Note: this will enable your user to use In-App Guidance Walkthroughs, allowing you to be taken through a guided tour of the sample app. The Walkthroughs permission set gets auto-created with In-App guidance activation.

    ```
    sf org assign permset -n Walkthroughs
    ```

1. Import sample data:

    ```
    sf data tree import -p data/sample-data-plan.json
    ```

1. Open the scratch org:

    ```
    sf org open
    ```

1. In **Setup**, under **Themes and Branding**, activate the **Lightning Lite** theme.

1. In App Launcher, select the **Dreamhouse** app.

## Installing Dreamhouse using an Unlocked Package

Follow this set of instructions if you want to deploy the app to a more permanent environment than a Scratch org or if you don't want to install the local developement tools. You can use a non source-tracked orgs such as a free [Developer Edition Org](https://developer.salesforce.com/signup) or a [Trailhead Playground](https://trailhead.salesforce.com/).

Make sure to start from a brand-new environment to avoid conflicts with previous work you may have done.

1. Log in to your org

1. Click [this link](https://login.salesforce.com/packaging/installPackage.apexp?p0=04tKY000000MF7uYAG) to install the Dreamhouse unlocked package in your org.

1. Select **Install for All Users**

1. In App Launcher, click **View all**, select the Dreamhouse app.

1. Click the **Settings** tab and click the **Import Data** button in the **Sample Data Import** component.

1. If you're attempting the [Quick Start](https://trailhead.salesforce.com/en/content/learn/projects/quick-start-dreamhouse-sample-app) on Trailhead, this step is required, but otherwise, skip:
    - Go to **Setup > Users > Permission Sets**.
    - Click **dreamhouse**.
    - Click **Manage Assignments**.
    - Check your user and click **Add Assignments**.

1. In **Setup**, under **Themes and Branding**, activate the **Lightning Lite** theme.

1. In App Launcher, select the **Dreamhouse** app.

## Installing Dreamhouse using a Developer Edition Org or a Trailhead Playground

Follow this set of instructions if you want to deploy the app to a more permanent environment than a Scratch org.
This includes non source-tracked orgs such as a [free Developer Edition Org](https://developer.salesforce.com/signup) or a [Trailhead Playground](https://trailhead.salesforce.com/).

Make sure to start from a brand-new environment to avoid conflicts with previous work you may have done.

1. Clone this repository:

    ```
    git clone https://github.com/trailheadapps/dreamhouse-lwc
    cd dreamhouse-lwc
    ```

1. Authorize your Trailhead Playground or Developer org and provide it with an alias (**mydevorg** in the command below):

    ```
    sf org login web -s -a mydevorg
    ```

1. Run this command in a terminal to deploy the app.

    ```
    sf project deploy start -d force-app
    ```

1. Assign the `dreamhouse` permission set to the default user.

    ```
    sf org assign permset -n dreamhouse
    ```

1. Import some sample data.

    ```
    sf data tree import -p ./data/sample-data-plan.json
    ```

1. If your org isn't already open, open it now:

    ```
    sf org open -o mydevorg
    ```

1. In **Setup**, under **Themes and Branding**, activate the **Lightning Lite** theme.

1. In App Launcher, select the **Dreamhouse** app.

## Note on Sample Data Import

The **Sample Data Import** card on the app’s Settings tab is only visible to users who have the **Manage Properties** custom permission (e.g. via the Manage Properties PSL). The import action is also enforced in Apex: if the user lacks that permission, the import fails with a clear error. Assign the **Manage Properties** PSL (or a permission set that includes `ManageProperties`) to allow users to see and run the import.

Properties inserted using the Salesforce CLI will appear as listed on TODAY() - 10 days. If you want to have this value randomized, perform the data import from the app Settings tab instead (as a user with Manage Properties).

## Optional Installation Instructions

This repository contains several files that are relevant if you want to integrate modern web development tooling to your Salesforce development processes, or to your continuous integration/continuous deployment processes.

### Code formatting

[Prettier](https://prettier.io 'https://prettier.io/') is a code formatter used to ensure consistent formatting across your code base. To use Prettier with Visual Studio Code, install [this extension](https://marketplace.visualstudio.com/items?itemName=esbenp.prettier-vscode) from the Visual Studio Code Marketplace. The [.prettierignore](/.prettierignore) and [.prettierrc](/.prettierrc) files are provided as part of this repository to control the behavior of the Prettier formatter.

> **Warning**
> The current Apex Prettier plugin version requires that you install Java 11 or above.

### Code linting

[ESLint](https://eslint.org/) is a popular JavaScript linting tool used to identify stylistic errors and erroneous constructs. To use ESLint with Visual Studio Code, install [this extension](https://marketplace.visualstudio.com/items?itemName=salesforce.salesforcedx-vscode-lwc) from the Visual Studio Code Marketplace. The [.eslintignore](/.eslintignore) file is provided as part of this repository to exclude specific files from the linting process in the context of Lightning Web Components development.

### Pre-commit hook

This repository also comes with a [package.json](./package.json) file that makes it easy to set up a pre-commit hook that enforces code formatting and linting by running Prettier and ESLint every time you `git commit` changes.

To set up the formatting and linting pre-commit hook:

1. Install [Node.js](https://nodejs.org) if you haven't already done so
1. Run `npm install` in your project's root folder to install the ESLint and Prettier modules (Note: Mac users should verify that Xcode command line tools are installed before running this command.)

Prettier and ESLint will now run automatically every time you commit changes. The commit will fail if linting errors are detected. You can also run the formatting and linting from the command line using the following commands (check out [package.json](./package.json) for the full list):

```
npm run lint
npm run prettier
```

## Code Tours

Code Tours are guided walkthroughs that will help you understand the app code better. To be able to run them, install the [CodeTour VSCode extension](https://marketplace.visualstudio.com/items?itemName=vsls-contrib.codetour).

## Credits

The app GeocodingService uses OpenStreetMap API to geocode property addresses. OpenStreetMap® is open data, licensed under the [Open Data Commons Open Database License (ODbL)](https://opendatacommons.org/licenses/odbl/) by the [OpenStreetMap Foundation (OSMF)](https://wiki.osmfoundation.org/wiki/Main_Page). You are free to copy, distribute, transmit and adapt OpenStreetMap data, as long as you credit OpenStreetMap and its contributors. If you alter or build upon our data, you may distribute the result only under the same licence. The [full legal code](https://opendatacommons.org/licenses/odbl/1-0/) explains your rights and responsibilities in regard to the service.
