public with sharing class PropertyController {
    private static final Decimal DEFAULT_MAX_PRICE = 9999999;
    private static final Integer DEFAULT_PAGE_SIZE = 9;
    // Custom permission API names for PSL/feature gating (namespaced in managed package)
    private static final String PERMISSION_VIEW_PROPERTIES = 'dreamhousePSL__ViewProperties';

    /**
     * Check if the running user has a custom permission (for PSL/feature gating).
     * Uses FeatureManagement.checkPermission() (Custom Permissions). Alternative: FeatureManagement.checkPackageBooleanValue() for package-level feature flags.
     * @param permissionApiName API name of the custom permission (e.g. ManageProperties, ViewPropertyMap, ViewProperties)
     * @return true if the user has the permission via PSL/permission set
     */
    @AuraEnabled(cacheable=true scope='global')
    public static Boolean hasPermission(String permissionApiName) {
        return FeatureManagement.checkPermission(permissionApiName);
    }

    /**
     * Endpoint that retrieves a paged and filtered list of properties.
     * Gated by ViewProperties custom permission (Starter PSL); returns empty result if user lacks permission.
     * @param searchKey String used for searching on property title, city and tags
     * @param maxPrice Maximum price
     * @param minBedrooms Minimum number of bedrooms
     * @param minBathrooms Minimum number of bathrooms
     * @param pageSize Number of properties per page
     * @param pageNumber Page number
     * @return PagedResult object holding the paged and filtered list of properties
     */
    @AuraEnabled(cacheable=true scope='global')
    public static PagedResult getPagedPropertyList(
        String searchKey,
        Decimal maxPrice,
        Integer minBedrooms,
        Integer minBathrooms,
        Integer pageSize,
        Integer pageNumber
    ) {
        // Gate by Custom Permission (ViewProperties / Starter PSL)
        if (!FeatureManagement.checkPermission(PERMISSION_VIEW_PROPERTIES)) {
            PagedResult empty = new PagedResult();
            empty.pageSize = pageSize != null ? (Integer) pageSize : DEFAULT_PAGE_SIZE;
            empty.pageNumber = pageNumber != null ? (Integer) pageNumber : 1;
            empty.totalItemCount = 0;
            empty.records = new List<Property__c>();
            return empty;
        }
        // Normalize inputs
        Decimal safeMaxPrice = maxPrice ?? DEFAULT_MAX_PRICE;
        Integer safeMinBedrooms = minBedrooms ?? 0;
        Integer safeMinBathrooms = minBathrooms ?? 0;
        Integer safePageSize = pageSize ?? DEFAULT_PAGE_SIZE;
        Integer safePageNumber = pageNumber ?? 1;

        String searchPattern = '%' + searchKey + '%';
        Integer offset = (safePageNumber - 1) * safePageSize;

        PagedResult result = new PagedResult();
        result.pageSize = safePageSize;
        result.pageNumber = safePageNumber;
        result.totalItemCount = [
            SELECT COUNT()
            FROM Property__c
            WHERE
                (Name LIKE :searchPattern
                OR City__c LIKE :searchPattern
                OR Tags__c LIKE :searchPattern)
                AND Price__c <= :safeMaxPrice
                AND Beds__c >= :safeMinBedrooms
                AND Baths__c >= :safeMinBathrooms
        ];
        result.records = [
            SELECT
                Id,
                Name,
                Address__c,
                City__c,
                State__c,
                Description__c,
                Price__c,
                Baths__c,
                Beds__c,
                Thumbnail__c,
                Location__Latitude__s,
                Location__Longitude__s
            FROM Property__c
            WHERE
                (Name LIKE :searchPattern
                OR City__c LIKE :searchPattern
                OR Tags__c LIKE :searchPattern)
                AND Price__c <= :safeMaxPrice
                AND Beds__c >= :safeMinBedrooms
                AND Baths__c >= :safeMinBathrooms
            WITH USER_MODE
            ORDER BY Price__c
            LIMIT :safePageSize
            OFFSET :offset
        ];
        return result;
    }

    /**
     * Endpoint that retrieves pictures associated with a property.
     * Gated by ViewProperties custom permission (user must have Starter PSL or higher).
     * @param propertyId Property Id
     * @return List of ContentVersion holding the pictures, or null if no permission
     */
    @AuraEnabled(cacheable=true scope='global')
    public static List<ContentVersion> getPictures(Id propertyId) {
        if (!FeatureManagement.checkPermission(PERMISSION_VIEW_PROPERTIES)) {
            return null;
        }
        List<ContentDocumentLink> links = [
            SELECT Id, LinkedEntityId, ContentDocument.Title
            FROM ContentDocumentLink
            WHERE
                LinkedEntityId = :propertyId
                AND ContentDocument.FileType IN ('PNG', 'JPG', 'GIF')
            WITH USER_MODE
        ];

        if (links.isEmpty()) {
            return null;
        }

        Set<Id> contentIds = new Set<Id>();

        for (ContentDocumentLink link : links) {
            contentIds.add(link.ContentDocumentId);
        }

        return [
            SELECT Id, Title
            FROM ContentVersion
            WHERE ContentDocumentId IN :contentIds AND IsLatest = TRUE
            WITH USER_MODE
            ORDER BY CreatedDate
        ];
    }
}
