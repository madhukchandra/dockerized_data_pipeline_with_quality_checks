
DROP TABLE IF EXISTS public.land_tblnorthwind;

CREATE TABLE public.land_tblnorthwind AS
SELECT
    "orderID" AS orderid,
    "customerID" AS customerid,
    "employeeID" AS employeeid,

    NULLIF("orderDate", '')::DATE AS orderdate,
    NULLIF("requiredDate", '')::DATE AS requireddate,
    NULLIF("shippedDate", '')::DATE AS shippeddate,

    "shipVia" AS shipvia,
    "Freight" AS freight,
    "productID" AS productid,
    "unitPrice" AS unitprice,
    "quantity" AS quantity,
    "discount" AS discount,
    "companyName" AS companyname,
    "contactName" AS contactname,
    "contactTitle" AS contacttitle,

    "employees.lastName" AS employeeslastname,
    "employees.firstName" AS employeesfirstname,
    "employees.title" AS employeestitle,

    "productName" AS productname,
    "supplierID" AS supplierid,
    "categoryID" AS categoryid,
    "quantityPerUnit" AS quantityperunit,
    "unitPrice.1" AS unitprice1,
    "unitsInStock" AS unitsinstock,
    "unitsOnOrder" AS unitsonorder,
    "reorderLevel" AS reorderlevel,
    "discontinued" AS discontinued,
    "categoryName" AS categoryname,

    "suppliers.companyName" AS supplierscompanyname,
    "suppliers.contactName" AS supplierscontactname,
    "suppliers.contactTitle" AS supplierscontacttitle

FROM public.tblnorthwind;
