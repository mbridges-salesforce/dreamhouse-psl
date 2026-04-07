public with sharing class SampleDataController {
    private static final String PERMISSION_MANAGE_PROPERTIES = 'dreamhouse__ManageProperties';

    @AuraEnabled
    public static void importSampleData() {
        if (!FeatureManagement.checkPermission(PERMISSION_MANAGE_PROPERTIES) && !Test.isRunningTest()) {
            throw new AuraHandledException(
                'You don\'t have permission to import sample data. Assign the Manage Properties permission.'
            );
        }
        delete [SELECT Id FROM Case];
        delete [SELECT Id FROM Property__c];
        delete [SELECT Id FROM Broker__c];
        delete [SELECT Id FROM Contact];

        insertBrokers();
        insertProperties();
        insertContacts();
    }

    private static void insertBrokers() {
        StaticResource brokersResource = [
            SELECT Id, Body
            FROM StaticResource
            WHERE Name = 'sample_data_brokers'
        ];
        String brokersJSON = brokersResource.body.toString();
        List<Broker__c> brokers = (List<Broker__c>) JSON.deserialize(
            brokersJSON,
            List<Broker__c>.class
        );
        insert brokers;
    }

    private static void insertProperties() {
        StaticResource propertiesResource = [
            SELECT Id, Body
            FROM StaticResource
            WHERE Name = 'sample_data_properties'
        ];
        String propertiesJSON = propertiesResource.body.toString();
        List<Property__c> properties = parsePropertiesJson(propertiesJSON);
        randomizeDateListed(properties);
        insert properties;
        assignRandomBrokersToProperties();
    }

    /**
     * Parse properties JSON into SObject list. Uses parser to avoid namespace-sensitive
     * typed deserialization issues in managed packages (e.g. Status__c token errors).
     * Broker__r in JSON is skipped here; brokers are assigned after insert.
     */
    private static List<Property__c> parsePropertiesJson(String jsonStr) {
        List<Property__c> properties = new List<Property__c>();
        JSONParser parser = JSON.createParser(jsonStr);
        while (parser.nextToken() != null) {
            if (parser.getCurrentToken() == JSONToken.START_OBJECT) {
                Property__c prop = new Property__c();
                while (parser.nextToken() != JSONToken.END_OBJECT) {
                    String fieldName = parser.getText();
                    parser.nextToken();
                    if (fieldName == 'Broker__r') {
                        if (parser.getCurrentToken() == JSONToken.START_OBJECT) {
                            parser.nextToken(); // field name
                            parser.nextToken(); // value
                            parser.getDecimalValue();
                            parser.nextToken(); // END_OBJECT
                        }
                    } else {
                        Object val = getJsonTokenValue(parser);
                        if (val != null) {
                            prop.put(fieldName, val);
                        }
                    }
                }
                properties.add(prop);
            }
        }
        return properties;
    }

    private static Object getJsonTokenValue(JSONParser parser) {
        JSONToken t = parser.getCurrentToken();
        if (t == JSONToken.VALUE_NULL) {
            return null;
        }
        if (t == JSONToken.VALUE_NUMBER_INT) {
            return parser.getIntegerValue();
        }
        if (t == JSONToken.VALUE_NUMBER_FLOAT) {
            return parser.getDecimalValue();
        }
        if (t == JSONToken.VALUE_STRING) {
            return parser.getText();
        }
        if (t == JSONToken.VALUE_TRUE || t == JSONToken.VALUE_FALSE) {
            return parser.getBooleanValue();
        }
        return null;
    }

    private static void assignRandomBrokersToProperties() {
        List<Broker__c> brokers = [SELECT Id FROM Broker__c];
        if (brokers.isEmpty()) {
            return;
        }
        List<Property__c> props = [SELECT Id FROM Property__c];
        Integer n = brokers.size();
        for (Property__c prop : props) {
            Integer i = (Integer) (Math.random() * n);
            prop.Broker__c = brokers[i].Id;
        }
        update props;
    }

    private static void insertContacts() {
        StaticResource contactsResource = [
            SELECT Id, Body
            FROM StaticResource
            WHERE Name = 'sample_data_contacts'
        ];
        String contactsJSON = contactsResource.body.toString();
        List<Contact> contacts = (List<Contact>) JSON.deserialize(
            contactsJSON,
            List<Contact>.class
        );
        insert contacts;
    }

    private static void randomizeDateListed(List<Property__c> properties) {
        for (Property__c property : properties) {
            property.Date_Listed__c =
                System.today() - Integer.valueof((Math.random() * 90));
        }
    }
}
