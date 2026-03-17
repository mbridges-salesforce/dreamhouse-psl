import { LightningElement, api } from 'lwc';
import FORM_FACTOR from '@salesforce/client/formFactor';
import { NavigationMixin } from 'lightning/navigation';

const NS = 'dreamhousePSL__';

function getField(record, fieldName) {
    return record?.[NS + fieldName] ?? record?.[fieldName];
}

export default class PropertyTile extends NavigationMixin(LightningElement) {
    @api property;
    formFactor = FORM_FACTOR;

    get propertyName() {
        return getField(this.property, 'Name') ?? '';
    }

    get city() {
        return getField(this.property, 'City__c') ?? '';
    }

    get beds() {
        return getField(this.property, 'Beds__c');
    }

    get baths() {
        return getField(this.property, 'Baths__c');
    }

    get price() {
        return getField(this.property, 'Price__c');
    }

    get thumbnail() {
        return getField(this.property, 'Thumbnail__c') ?? '';
    }

    handlePropertySelected() {
        if (FORM_FACTOR === 'Small') {
            // In Phones, navigate to property record page directly
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.property.Id,
                    objectApiName: 'dreamhousePSL__Property__c',
                    actionName: 'view'
                }
            });
        } else {
            // In other devices, send message to other cmps on the page
            const selectedEvent = new CustomEvent('selected', {
                detail: this.property.Id
            });
            this.dispatchEvent(selectedEvent);
        }
    }

    get backgroundImageStyle() {
        return `background-image:url(${this.thumbnail})`;
    }
}
