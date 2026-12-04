# Source Data Quality Assessment

Schema: shop

## 1\. Primary Key Assessment

### order\_items

Primary key columns: order\_item\_id

* Rows with missing primary-key values: 0
* Duplicate primary-key combinations: 0

### payments

Primary key columns: payment\_id

* Rows with missing primary-key values: 0
* Duplicate primary-key combinations: 0

### customers

Primary key columns: customer\_id

* Rows with missing primary-key values: 0
* Duplicate primary-key combinations: 0

### categories

Primary key columns: category\_id

* Rows with missing primary-key values: 0
* Duplicate primary-key combinations: 0

### addresses

Primary key columns: address\_id

* Rows with missing primary-key values: 0
* Duplicate primary-key combinations: 0

### products

Primary key columns: product\_id

* Rows with missing primary-key values: 0
* Duplicate primary-key combinations: 0

### orders

Primary key columns: order\_id

* Rows with missing primary-key values: 0
* Duplicate primary-key combinations: 0

## 2\. Foreign Key Assessment

### Relationship 1: order\_items -> orders

* Child columns: order\_id
* Parent columns: order\_id
* Orphan records: 0

### Relationship 2: order\_items -> products

* Child columns: product\_id
* Parent columns: product\_id
* Orphan records: 0

### Relationship 1: payments -> orders

* Child columns: order\_id
* Parent columns: order\_id
* Orphan records: 0

### Relationship 1: addresses -> customers

* Child columns: customer\_id
* Parent columns: customer\_id
* Orphan records: 0

### Relationship 1: products -> categories

* Child columns: category\_id
* Parent columns: category\_id
* Orphan records: 0

### Relationship 1: orders -> customers

* Child columns: customer\_id
* Parent columns: customer\_id
* Orphan records: 0

### Relationship 2: orders -> addresses

* Child columns: shipping\_address\_id
* Parent columns: address\_id
* Orphan records: 0

