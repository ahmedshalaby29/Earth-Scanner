Feature: Submit Reviews & Ratings (FR-32.1)
  As a regular user
  I want to submit a rating and review for my completed trips
  So that I can share my experience and provide feedback

  Background:
    Given the application is running

  Scenario: Submit review for completed/purchased trip
    Given I register as a new user with email "reviewer@test.com"
    And I am logged in as "reviewer@test.com"
    And a completed trip exists that I have purchased
    When I navigate to the trip details page
    And I submit a review with rating 5 and text "Amazing trip!"
    Then I should see "Review submitted successfully"
    And I should see my review with rating 5
    And I should see "Amazing trip!"

  Scenario: Submit rating without review text
    Given I register as a new user with email "rater@test.com"
    And I am logged in as "rater@test.com"
    And a completed trip exists that I have purchased
    When I navigate to the trip details page
    And I submit a review with rating 4 and empty text
    Then I should see "Review submitted successfully"
    And I should see my review with rating 4

  Scenario: Attempt to review uncompleted trip
    Given I register as a new user with email "early@test.com"
    And I am logged in as "early@test.com"
    And a future trip exists that I have purchased
    When I navigate to the trip details page
    Then I should not see a review form

  Scenario: Attempt to review non-purchased trip
    Given I register as a new user with email "nonbuyer@test.com"
    And I am logged in as "nonbuyer@test.com"
    And a completed trip exists that I have not purchased
    When I navigate to the trip details page
    Then I should not see a review form

  Scenario: Cannot submit duplicate review for same trip
    Given I register as a new user with email "duplicate@test.com"
    And I am logged in as "duplicate@test.com"
    And a completed trip exists that I have purchased
    And I have already reviewed the trip
    When I navigate to the trip details page
    Then I should not see a review form
    And I should see my existing review

  Scenario: View reviews from other users
    Given I register as a new user with email "viewer@test.com"
    And another user "other@test.com" has reviewed a completed trip
    And I am logged in as "viewer@test.com"
    When I navigate to that trip details page
    Then I should see the review from "other@test.com"
