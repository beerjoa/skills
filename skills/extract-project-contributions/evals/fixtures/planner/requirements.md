# Order Cancellation — Requirements

Author: Sample Planner
Status: Approved draft
Last updated: 2024-02-20

## Cancellation cutoff

Defined by Sample Planner: customers can cancel an order until 24 hours
before the scheduled delivery date. After the cutoff, a cancellation request
is rejected and the customer is directed to the support flow.

## Cancellation reason codes

Defined by Sample Planner: every cancellation must carry one reason code:
`changed-mind`, `found-better-price`, `delivery-too-late`, or `other`. The
reason code is recorded with the cancellation for later analysis.

## Release impact

Estimated by the engineering team (owner not recorded): the cutoff check is
a small backend change and no data migration is expected.
