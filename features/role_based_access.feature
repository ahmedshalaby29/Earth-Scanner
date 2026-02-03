# User Story: Role-Based Access Control
Feature: Role-Based Access Control
  As a system
  I want to restrict features based on user roles (admin or regular user)
  So that each user only accesses authorized functionalities

  Background:
    Given I am logged in as a regular user

  # Admin-only route access
  Scenario: Regular user cannot access trip creation page
    When I navigate to "/trips/new"
    Then I should be redirected to "/trips"
    And I should see an error message "You are not authorized to create trips."

  Scenario: Regular user cannot access trip edit page
    Given a trip exists created by an admin
    When I navigate to the trip edit page
    Then I should be redirected to "/trips"
    And I should see an error message "You are not authorized to edit trips."

  Scenario: Admin can access trip creation page
    Given I am logged in as an admin
    When I navigate to "/trips/new"
    Then I should see "Create New Trip"

  Scenario: Admin can access trip edit page for their own trip
    Given I am logged in as an admin
    And a trip exists created by me
    When I navigate to the trip edit page
    Then I should see "Edit Trip"

  # UI element visibility
  Scenario: Regular user does not see "Create New Trip" button
    When I navigate to trips page
    Then I should not see a button with text "Create New Trip"

  Scenario: Admin sees "Create New Trip" button
    Given I am logged in as an admin
    When I navigate to trips page
    Then I should see a button with text "Create New Trip"

  Scenario: Regular user does not see edit button on trip details
    Given a trip exists created by an admin
    When I navigate to the trip details page
    Then I should not see an edit button

  Scenario: Admin sees edit button on their own trip
    Given I am logged in as an admin
    And a trip exists created by me
    When I navigate to the trip details page
    Then I should see an edit button

  Scenario: Regular user does not see delete button on trip details
    Given a trip exists created by an admin
    When I navigate to the trip details page
    Then I should not see a delete button

  Scenario: Admin sees delete button on their own trip
    Given I am logged in as an admin
    And a trip exists created by me
    When I navigate to the trip details page
    Then I should see a delete button

  # Access to authenticated routes
  Scenario: Unauthenticated user cannot access trips page
    Given I am logged out
    When I navigate to trips page
    Then I should be redirected to "/login"
    And I should see an error message "You must be logged in to access this page."

  Scenario: Authenticated user can access trips page
    When I navigate to trips page
    Then I should see "Available Trips"


