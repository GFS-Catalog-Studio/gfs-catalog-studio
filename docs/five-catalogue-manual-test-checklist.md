# Five-Catalogue System — Phone-Friendly Test Checklist

This checklist is for the development branch only. Do not use real customer payments during these checks.

## A. Customer dashboard access
- [ ] Sign in with a test customer account that has an active subscription.
- [ ] Confirm the dashboard opens and the subscription status/expiry is visible.
- [ ] Confirm **My Catalogues** appears before **Add Products**.
- [ ] Confirm the customer can open My Catalogues and see the create-catalogue form.
- [ ] Confirm a customer with no catalogue sees five included slots available.

## B. Included catalogue slots
- [ ] Create the first catalogue using a unique test slug.
- [ ] Confirm it appears in the catalogue list.
- [ ] Confirm the slot count changes from 0/5 to 1/5.
- [ ] Create additional test catalogues until five slots are used.
- [ ] Confirm the dashboard reports 5/5 and does not offer a sixth included catalogue.
- [ ] Confirm each catalogue has its own name, slug, details, and editor preview.
- [ ] Confirm existing catalogues belonging to older customers remain visible and are not deleted or hidden by the new five-slot display.

## C. Catalogue editing and public visibility
- [ ] Open each catalogue's owner preview from the customer dashboard.
- [ ] Confirm the preview says it is private/preview mode and provides a way back to the dashboard.
- [ ] Edit catalogue details and confirm the saved details appear in the preview.
- [ ] Publish one test catalogue and verify its public link in a signed-out/incognito browser.
- [ ] Unpublish it and confirm the public link no longer exposes it.
- [ ] Confirm the permanent slug/link does not change when the catalogue details are edited.

## D. Products and photos
- [ ] Add a test product with one photo.
- [ ] Add a second test product with two photos.
- [ ] Add a third test product with three photos.
- [ ] Confirm all selected photos display in the customer product list and catalogue preview.
- [ ] Confirm product names, prices, descriptions, categories, sizes, and product codes display correctly.
- [ ] Confirm the product code is assigned automatically.
- [ ] Edit a product and verify the saved changes appear in the owner preview.
- [ ] Hide a product and confirm it is hidden from the public catalogue but remains visible in owner preview.
- [ ] Show the product again and confirm it returns to the public catalogue.
- [ ] Delete only a disposable test product and confirm the confirmation identifies the correct product and catalogue.
- [ ] Confirm deleting a product does not cause its product code to be reused.
- [ ] Confirm the customer dashboard displays the selected catalogue's current product count against the 1,000-product allowance.
- [ ] Confirm the customer add-product form checks the current count before uploading photos and blocks adding when the catalogue already contains 1,000 products.
- [ ] Confirm editing an existing product remains available when the catalogue already contains 1,000 products.
- [ ] Confirm each catalogue accepts up to 1,000 product records in the isolated test database.
- [ ] Confirm an attempted 1,001st product is rejected by the database.
- [ ] Confirm each product accepts up to three photos.
- [ ] Confirm an attempted fourth photo is rejected.
- [ ] Confirm the maximum is 3,000 product photos per catalogue when all 1,000 products have three photos.

## E. WhatsApp ordering
- [ ] Open a product from the public catalogue.
- [ ] Tap the WhatsApp order link.
- [ ] Confirm the message contains the correct business name, product name, product code, price (when present), and catalogue/product link.
- [ ] Confirm the WhatsApp number belongs to the test catalogue.

## F. Limits and billing — NOT YET VERIFIED
- [ ] The five-slot restriction currently exists in the customer interface only. It still needs trusted database-side enforcement before production.
- [ ] Owner-confirmed rule: 1,000 product records per catalogue, with up to three photos per product (maximum 3,000 product photos per catalogue).
- [ ] The dashboard count check is only a convenience guard. The product and photo limits still need database-side enforcement and testing. Do not assume the draft limit is live.
- [ ] Extra-catalogue monthly/yearly prices have not been approved. Do not display a proposed price or charge customers for extra slots.
- [ ] Extra-catalogue checkout, verified webhook activation, entitlement expiry, refunds, and renewal handling are not implemented yet.
- [ ] Do not use real Paystack payments to test this unfinished feature.

## G. Release gate
Do not merge this branch into the production branch or deploy it to the live customer site until:
1. The customer flows above have been tested in a real isolated test environment.
2. Database-side slot and product limits are implemented and tested.
3. Existing catalogues are confirmed to be grandfathered.
4. Extra-catalogue payment and entitlement handling is implemented and tested, if included in the release.
5. Existing subscription payment and renewal flows pass regression tests.
6. Security/RLS review is complete.
7. The owner explicitly approves the production rollout.
