Feature: Trip Status Labels
  As a regular user
  I want purchased and sold-out trips to be visually highlighted
  So that I can easily distinguish which ones I can book

  Background:
    Given I am a regular user

  Scenario: View sold-out trip → label visible
    Given there is a sold out trip
    When I visit the trips page
    Then I should see a gray "Sold Out" label on the trip card

  Scenario: View purchased trip → green label visible
    Given I have purchased a ticket for a trip
    When I visit the trips page
    Then I should see a green "Purchased" label on the trip card

  Scenario: Available trip has no status label
    Given there is a trip with 10 available tickets
    When I visit the trips page
    Then I should not see a "Purchased" label on the trip card
    And I should not see a "Sold Out" label on the trip card

  Scenario: Purchased label takes precedence over sold-out
    Given there is a trip with 1 available ticket
    And I have purchased a ticket for the trip
    When I visit the trips page
    Then I should see a green "Purchased" label on the trip card
    And I should not see a "Sold Out" label on the trip card

  Scenario: Purchased label disappears after returning ticket
    Given I have purchased a ticket for a trip
    And I have returned my ticket for the trip
    When I visit the trips page
    Then I should not see a "Purchased" label on the trip card

