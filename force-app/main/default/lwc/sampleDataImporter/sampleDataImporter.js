import { LightningElement } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import importSampleData from '@salesforce/apex/SampleDataController.importSampleData';
// PSL/feature gating: show import only when user has ManageProperties (e.g. Manage Properties PSL).
import hasManageProperties from '@salesforce/customPermission/ManageProperties';

export default class SampleDataImporter extends LightningElement {
    /** True when user has ManageProperties custom permission. Hides the card when false. */
    get canManageProperties() {
        return !!hasManageProperties;
    }

    handleImportSampleData() {
        importSampleData()
            .then(() => {
                const evt = new ShowToastEvent({
                    title: 'Success',
                    message: 'Sample data successfully imported',
                    variant: 'success'
                });
                this.dispatchEvent(evt);
            })
            .catch((e) => {
                const evt = new ShowToastEvent({
                    title: 'Error while importing data',
                    message: e.message,
                    variant: 'error'
                });
                this.dispatchEvent(evt);
            });
    }
}
