Feature: Edit and Delete Reviews
  As a regular user
  I want to modify or remove my previously submitted reviews
  So that I can update my feedback or remove it if needed

  Background:
    Given the application is running

  Scenario: User can update review rating and text
    Given I register as a new user with email "editor@test.com"
    And I am logged in as "editor@test.com"
    And a completed trip exists that I have purchased
    And I have submitted a review with rating 3 and text "Initial review"
    When I navigate to the trip details page
    And I click the edit button on my review
    And I update the rating to 5
    And I update the review text to "Updated review - much better!"
    And I submit the updated review
    Then I should see "Review updated successfully"
    And I should see my review with rating 5
    And I should see "Updated review - much better!"

  Scenario: User can update only rating without changing text
    Given I register as a new user with email "rater@test.com"
    And I am logged in as "rater@test.com"
    And a completed trip exists that I have purchased
    And I have submitted a review with rating 2 and text "Original text"
    When I navigate to the trip details page
    And I click the edit button on my review
    And I update the rating to 4
    And I submit the updated review
    Then I should see "Review updated successfully"
    And I should see my review with rating 4
    And I should see "Original text"

  Scenario: User can delete their review
    Given I register as a new user with email "deleter@test.com"
    And I am logged in as "deleter@test.com"
    And a completed trip exists that I have purchased
    And I have submitted a review with rating 4 and text "Review to delete"
    When I navigate to the trip details page
    And I click the delete button on my review
    And I confirm the deletion
    Then I should see "Review deleted successfully"
    And I should not see my review
    And I should see the review form again

  Scenario: User cannot edit another user's review
    Given I register as a new user with email "user1@test.com"
    And another user "user2@test.com" has reviewed a completed trip
    And I am logged in as "user1@test.com"
    When I navigate to that trip details page
    Then I should not see edit button on the review from "user2@test.com"
    And I should not see delete button on the review from "user2@test.com"

  Scenario: Changes update immediately after edit
    Given I register as a new user with email "immediate@test.com"
    And I am logged in as "immediate@test.com"
    And a completed trip exists that I have purchased
    And I have submitted a review with rating 3 and text "Old text"
    When I navigate to the trip details page
    And I click the edit button on my review
    And I update the rating to 5
    And I update the review text to "New text"
    And I submit the updated review
    Then I should immediately see my review with rating 5
    And I should immediately see "New text"
    And the review should not show the edit form anymore

  Scenario: User can cancel editing review
    Given I register as a new user with email "canceler@test.com"
    And I am logged in as "canceler@test.com"
    And a completed trip exists that I have purchased
    And I have submitted a review with rating 4 and text "Original"
    When I navigate to the trip details page
    And I click the edit button on my review
    And I update the rating to 1
    And I update the review text to "Changed"
    And I click cancel
    Then I should see my review with rating 4
    And I should see "Original"
    And the edit form should not be visible

  Scenario: Deleting review removes it from system and allows new review
    Given I register as a new user with email "newreview@test.com"
    And I am logged in as "newreview@test.com"
    And a completed trip exists that I have purchased
    And I have submitted a review with rating 2 and text "Bad review"
    When I navigate to the trip details page
    And I click the delete button on my review
    And I confirm the deletion
    Then I should see "Review deleted successfully"
    And I should not see my review
    And I should see the review form
    When I submit a new review with rating 5 and text "Great trip!"
    Then I should see "Review submitted successfully"
    And I should see my new review with rating 5

