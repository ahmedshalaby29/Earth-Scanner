Feature: Redeem Loyalty Points During Booking
  As a regular user
  I want to redeem my accumulated loyalty points during the booking process
  So that I can get discounts on my trip purchases

  Background:
    Given the application is running

  Scenario: User can redeem available points during booking
    Given I register as a new user with email "pointsuser@test.com"
    And I am logged in as "pointsuser@test.com"
    And I have 50 loyalty points
    And a future trip exists with price €100.00
    When I visit the trip details page
    Then I should see my loyalty points balance
    And I should see an option to redeem points
    When I enter 10 points to redeem
    Then the final price should update to €90.00
    When I complete the purchase
    Then I should have 40 loyalty points remaining
    And the booking should be confirmed

  Scenario: User cannot redeem more points than available
    Given I register as a new user with email "limited@test.com"
    And I am logged in as "limited@test.com"
    And I have 5 loyalty points
    And a future trip exists with price €100.00
    When I visit the trip details page
    And I try to enter 10 points to redeem
    Then I should see an error that I cannot redeem more points than available
    And the points input should be limited to 5

  Scenario: Final price updates immediately after applying points
    Given I register as a new user with email "realtime@test.com"
    And I am logged in as "realtime@test.com"
    And I have 30 loyalty points
    And a future trip exists with price €100.00
    When I visit the trip details page
    Then I should see the original price €100.00
    When I enter 15 points to redeem
    Then the final price should immediately update to €85.00
    When I change the points to 20
    Then the final price should immediately update to €80.00

  Scenario: Points are deducted only after successful confirmation
    Given I register as a new user with email "safe@test.com"
    And I am logged in as "safe@test.com"
    And I have 25 loyalty points
    And a future trip exists with price €100.00
    When I visit the trip details page
    And I enter 10 points to redeem
    Then I should still have 25 loyalty points
    When I complete the purchase successfully
    Then I should have 15 loyalty points remaining
    And the points should be deducted from my account

  Scenario: User can choose not to redeem points
    Given I register as a new user with email "optional@test.com"
    And I am logged in as "optional@test.com"
    And I have 20 loyalty points
    And a future trip exists with price €100.00
    When I visit the trip details page
    And I complete the purchase without redeeming points
    Then I should pay the full price €100.00
    And I should still have 20 loyalty points

  Scenario: Points redemption applies 1 point = €1 discount
    Given I register as a new user with email "discount@test.com"
    And I am logged in as "discount@test.com"
    And I have 50 loyalty points
    And a future trip exists with price €100.00
    When I visit the trip details page
    And I enter 25 points to redeem
    Then the discount should be €25.00
    And the final price should be €75.00

  Scenario: Cannot redeem points for past trips
    Given I register as a new user with email "past@test.com"
    And I am logged in as "past@test.com"
    And I have 10 loyalty points
    And a past trip exists
    When I visit the trip details page
    Then I should not see an option to redeem points

  Scenario: Points redemption works with multiple quantity tickets
    Given I register as a new user with email "multiple@test.com"
    And I am logged in as "multiple@test.com"
    And I have 30 loyalty points
    And a future trip exists with price €50.00 and 5 available tickets
    When I visit the trip details page
    And I select quantity 2
    And I enter 20 points to redeem
    Then the final price should be €80.00
    When I complete the purchase
    Then I should have 10 loyalty points remaining

