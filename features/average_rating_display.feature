Feature: Average Rating Display on Trip List
  As a user
  I want to see the average rating on the trip list
  So that I can quickly compare trip quality

  Background:
    Given the application is running

  Scenario: Display average rating on trip list when reviews exist
    Given I register as a new user with email "viewer@test.com"
    And I am logged in as "viewer@test.com"
    And a trip exists with multiple reviews
    When I navigate to the trip list page
    Then I should see the average rating displayed for the trip
    And the average rating should match the value on the trip details page

  Scenario: Do not display rating when trip has no reviews
    Given I register as a new user with email "newuser@test.com"
    And I am logged in as "newuser@test.com"
    And a trip exists with no reviews
    When I navigate to the trip list page
    Then I should not see a rating displayed for the trip

  Scenario: Average rating updates when new review is added
    Given I register as a new user with email "updater@test.com"
    And I am logged in as "updater@test.com"
    And a trip exists with one review rating 5
    When I navigate to the trip list page
    Then I should see average rating "5.0" for the trip
    When another user adds a review with rating 3 to the trip
    And I refresh the trip list page
    Then I should see average rating "4.0" for the trip

  Scenario: Average rating updates when review is edited
    Given I register as a new user with email "editor@test.com"
    And I am logged in as "editor@test.com"
    And a trip exists that I have reviewed with rating 3
    When I navigate to the trip list page
    Then I should see average rating "3.0" for the trip
    When I edit my review to rating 5
    And I navigate to the trip list page
    Then I should see average rating "5.0" for the trip

  Scenario: Average rating updates when review is deleted
    Given I register as a new user with email "deleter@test.com"
    And I am logged in as "deleter@test.com"
    And a trip exists with two reviews: rating 5 and rating 3
    When I navigate to the trip list page
    Then I should see average rating "4.0" for the trip
    When one review is deleted
    And I navigate to the trip list page
    Then I should see the updated average rating for the trip

