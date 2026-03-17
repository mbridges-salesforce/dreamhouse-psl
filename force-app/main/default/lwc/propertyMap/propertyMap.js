import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import {
    subscribe,
    unsubscribe,
    MessageContext
} from 'lightning/messageService';
import PROPERTYSELECTEDMC from '@salesforce/messageChannel/PropertySelected__c';
// PSL/feature gating: use Custom Permissions to hide/show UI (alternative: @salesforce/userPermission for standard permissions).
// Premium tier: map visible only when user has ViewPropertyMap (Premium PSL). Namespaced for managed package.
import hasViewPropertyMap from '@salesforce/customPermission/ViewPropertyMap';

const NS = 'dreamhousePSL__';

function getFieldValueFromFields(dataFields, fieldName) {
    const field = dataFields?.[NS + fieldName] ?? dataFields?.[fieldName];
    return field?.value;
}

// Location compound sub-fields must be namespaced in 2GP (e.g. dreamhousePSL__Location__Latitude__s).
const fields = [
    'dreamhousePSL__Property__c.Name',
    'dreamhousePSL__Property__c.dreamhousePSL__Address__c',
    'dreamhousePSL__Property__c.dreamhousePSL__City__c',
    'dreamhousePSL__Property__c.dreamhousePSL__Location__Latitude__s',
    'dreamhousePSL__Property__c.dreamhousePSL__Location__Longitude__s'
];

export default class PropertyMap extends LightningElement {
    address;
    error;
    markers;
    propertyId;
    subscription = null;
    zoomLevel = 14;

    /** True when user has ViewPropertyMap custom permission (Premium PSL). Controls visibility of map in template. */
    get isPremium() {
        return !!hasViewPropertyMap;
    }

    @wire(MessageContext)
    messageContext;

    @wire(getRecord, { recordId: '$propertyId', fields })
    wiredRecord({ error, data }) {
        if (data) {
            this.error = undefined;
            const f = data.fields;
            const address = getFieldValueFromFields(f, 'Address__c');
            const city = getFieldValueFromFields(f, 'City__c');
            const lat = getFieldValueFromFields(f, 'Location__Latitude__s');
            const lng = getFieldValueFromFields(f, 'Location__Longitude__s');
            const name = getFieldValueFromFields(f, 'Name');
            this.address = [address, city].filter(Boolean).join(', ');
            this.markers = [
                {
                    location: {
                        Latitude: lat,
                        Longitude: lng
                    },
                    title: name ?? '',
                    description: `<b>Address</b>: ${address ?? ''}`,
                    mapIcon: {
                        path: 'M1472 992v480q0 26-19 45t-45 19h-384v-384h-256v384h-384q-26 0-45-19t-19-45v-480q0-1 .5-3t.5-3l575-474 575 474q1 2 1 6zm223-69l-62 74q-8 9-21 11h-3q-13 0-21-7l-692-577-692 577q-12 8-24 7-13-2-21-11l-62-74q-8-10-7-23.5t11-21.5l719-599q32-26 76-26t76 26l244 204v-195q0-14 9-23t23-9h192q14 0 23 9t9 23v408l219 182q10 8 11 21.5t-7 23.5z',
                        fillColor: '#f28b00',
                        fillOpacity: 1,
                        strokeWeight: 1,
                        scale: 0.02
                    }
                }
            ];
        } else if (error) {
            this.error = error;
            this.address = undefined;
            this.markers = [];
        }
    }

    @api
    get recordId() {
        return this.propertyId;
    }

    set recordId(propertyId) {
        this.propertyId = propertyId;
    }

    connectedCallback() {
        this.subscription = subscribe(
            this.messageContext,
            PROPERTYSELECTEDMC,
            (message) => {
                this.handlePropertySelected(message);
            }
        );
    }

    disconnectedCallback() {
        unsubscribe(this.subscription);
        this.subscription = null;
    }

    handlePropertySelected(message) {
        this.propertyId = message.propertyId;
    }
}
