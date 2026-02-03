# AC-FR08.2: Trip Picture Management
Feature: Manage Trip Pictures
  As an admin
  I want to upload pictures while creating a trip
  So that users can visually identify and engage with trip offers

  Background:
    Given I am logged in as an admin

  # AC-FR08.2-01: Upload main picture during creation
  Scenario: Create trip with main picture
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I upload a main picture "paris.jpg"
    And I submit the trip form
    Then I should see "Trip created successfully"
    And the trip should have a main picture
    When I view the created trip
    Then I should see the uploaded picture

  # AC-FR08.2-02: Supported file formats
  Scenario Outline: Upload picture with different formats
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I upload a main picture with format "<format>"
    And I submit the trip form
    Then I should see "<result>"

    Examples:
      | format | result                    |
      | jpg    | Trip created successfully |
      | jpeg   | Trip created successfully |
      | png    | Trip created successfully |
      | gif    | Trip created successfully |

  # AC-FR08.2-03: File size validation
  Scenario: Upload picture exceeding max size
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I upload a main picture larger than 5MB
    And I submit the trip form
    Then I should see "File is too large"

  # AC-FR08.2-04: Upload valid size picture
  Scenario: Upload picture within size limit
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I upload a main picture of 3MB
    And I submit the trip form
    Then I should see "Trip created successfully"

  # AC-FR08.2-05: Upload additional pictures
  Scenario: Create trip with multiple pictures
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I upload a main picture "main.jpg"
    And I upload additional pictures:
      | picture1.jpg |
      | picture2.jpg |
      | picture3.jpg |
    And I submit the trip form
    Then I should see "Trip created successfully"
    When I view the created trip
    Then I should see a carousel with 4 pictures

  # AC-FR08.2-06: Maximum 10 additional pictures
  Scenario: Upload too many additional pictures
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I upload a main picture "main.jpg"
    And I upload 11 additional pictures
    And I submit the trip form
    Then I should see "Too many additional pictures"
    And the trip should not be created

  # AC-FR08.2-07: Upload exactly 10 additional pictures
  Scenario: Upload maximum allowed additional pictures
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I upload a main picture "main.jpg"
    And I upload 10 additional pictures
    And I submit the trip form
    Then I should see "Trip created successfully"
    When I view the created trip
    Then I should see a carousel with 11 pictures

  # AC-FR08.2-08: No picture uploaded - optional field
  Scenario: Create trip without pictures
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I submit the trip form
    Then I should see "Trip created successfully"
    When I view the created trip
    Then I should not see any pictures

  # AC-FR08.2-09: Remove uploaded picture before submit
  Scenario: Cancel picture upload
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I upload a main picture "test.jpg"
    And I see the picture preview
    And I click the remove button for the picture
    Then the picture preview should be removed
    When I submit the trip form
    Then I should see "Trip created successfully"
    And the trip should not have a main picture

  # AC-FR08.2-10: Picture preview shown after selection
  Scenario: View picture preview before submission
    When I navigate to the create trip page
    And I upload a main picture "preview.jpg"
    Then I should see a preview of "preview.jpg"
    And I should see the file name
    And I should see the file size

  # AC-FR08.2-11: Unsupported file format
  Scenario Outline: Upload unsupported file format
    When I navigate to the create trip page
    And I fill in all required trip fields
    And I try to upload a file with format "<format>"
    And I submit the trip form
    Then I should see "File type not accepted"

    Examples:
      | format |
      | pdf    |
      | txt    |
      | doc    |
      | mp4    |

  # AC-FR08.2-12: Pictures displayed in trip list
  Scenario: Main picture shown in trip list
    Given I create a trip with main picture "landmark.jpg"
    When I navigate to trips page
    Then I should see "landmark.jpg" in the trip card

  # AC-FR08.2-13: Pictures stored with correct trip
  Scenario: Verify picture belongs to correct trip
    When I create trip "A" with picture "pictureA.jpg"
    And I create trip "B" with picture "pictureB.jpg"
    When I view trip "A"
    Then I should see "pictureA.jpg"
    When I view trip "B"
    Then I should see "pictureB.jpg"
