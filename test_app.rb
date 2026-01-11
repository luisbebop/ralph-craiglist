# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'

require 'minitest/autorun'
require 'rack/test'
require 'sqlite3'
require 'fileutils'

# Use a separate test database
TEST_DB_PATH = 'test_ralph.db'

# Remove test database if it exists
FileUtils.rm_f(TEST_DB_PATH)

# Override DB constant before loading app
module DatabaseOverride
  def self.included(base)
    # Create test database
    test_db = SQLite3::Database.new(TEST_DB_PATH)
    test_db.results_as_hash = true
    test_db.execute <<-SQL
      CREATE TABLE IF NOT EXISTS listings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        category TEXT NOT NULL,
        price TEXT,
        email TEXT NOT NULL,
        location TEXT,
        verified INTEGER DEFAULT 0,
        token TEXT NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );
    SQL
    Object.const_set(:TEST_DB, test_db)
  end
end

# Load app with test database
require_relative 'app'

class RalphAppTest < Minitest::Test
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  def setup
    # Clear and reset database before each test
    DB.execute('DELETE FROM listings')
  end

  def create_listing(attrs = {})
    defaults = {
      title: 'Test Listing',
      description: 'Test description',
      category: 'jobs',
      price: 'R$ 100',
      email: 'test@example.com',
      location: 'Sao Paulo, SP',
      verified: 0,
      token: 'testtoken123'
    }
    data = defaults.merge(attrs)

    DB.execute(
      'INSERT INTO listings (title, description, category, price, email, location, verified, token) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [data[:title], data[:description], data[:category], data[:price], data[:email], data[:location], data[:verified], data[:token]]
    )
    DB.last_insert_row_id
  end

  # Homepage Tests
  def test_homepage_loads
    get '/'
    assert last_response.ok?
    assert_includes last_response.body, 'ralph'
  end

  def test_homepage_shows_categories
    get '/'
    assert last_response.ok?
    %w[community housing jobs for-sale services gigs].each do |category|
      assert_includes last_response.body, "/category/#{category}"
    end
  end

  def test_homepage_shows_recent_listings
    create_listing(title: 'Verified Job Post', verified: 1)
    get '/'
    assert last_response.ok?
    assert_includes last_response.body, 'Verified Job Post'
  end

  def test_homepage_does_not_show_unverified_listings
    create_listing(title: 'Unverified Listing', verified: 0)
    get '/'
    assert last_response.ok?
    refute_includes last_response.body, 'Unverified Listing'
  end

  # Category Tests
  def test_category_page_loads
    get '/category/jobs'
    assert last_response.ok?
    assert_includes last_response.body, 'jobs'
  end

  def test_category_shows_only_verified
    create_listing(title: 'Verified Job', category: 'jobs', verified: 1)
    create_listing(title: 'Unverified Job', category: 'jobs', verified: 0)

    get '/category/jobs'
    assert last_response.ok?
    assert_includes last_response.body, 'Verified Job'
    refute_includes last_response.body, 'Unverified Job'
  end

  def test_category_filters_correctly
    create_listing(title: 'Job Listing', category: 'jobs', verified: 1)
    create_listing(title: 'Housing Listing', category: 'housing', verified: 1)

    get '/category/jobs'
    assert last_response.ok?
    assert_includes last_response.body, 'Job Listing'
    refute_includes last_response.body, 'Housing Listing'
  end

  def test_invalid_category_returns_404
    get '/category/invalid'
    assert_equal 404, last_response.status
    assert_includes last_response.body, 'Category not found'
  end

  # Posting Tests
  def test_post_form_loads
    get '/post'
    assert last_response.ok?
    assert_includes last_response.body, 'Post a New Listing'
    assert_includes last_response.body, '<form'
  end

  def test_create_listing
    post '/post', {
      title: 'New Listing',
      description: 'A great item',
      category: 'for-sale',
      price: 'R$ 500',
      email: 'seller@example.com',
      location: 'Rio de Janeiro, RJ'
    }

    assert last_response.ok?

    listing = DB.execute('SELECT * FROM listings WHERE title = ?', ['New Listing']).first
    refute_nil listing
    assert_equal 0, listing['verified']
    refute_nil listing['token']
  end

  def test_create_listing_returns_verification_link
    post '/post', {
      title: 'Test Post',
      description: 'Test',
      category: 'services',
      email: 'test@test.com'
    }

    assert last_response.ok?
    assert_includes last_response.body, '/verify/'
    assert_includes last_response.body, 'verification'
  end

  def test_required_fields_validation_missing_title
    post '/post', {
      title: '',
      category: 'jobs',
      email: 'test@example.com'
    }

    assert last_response.ok?
    assert_includes last_response.body, 'Title and email are required'
  end

  def test_required_fields_validation_missing_email
    post '/post', {
      title: 'Test Title',
      category: 'jobs',
      email: ''
    }

    assert last_response.ok?
    assert_includes last_response.body, 'Title and email are required'
  end

  def test_invalid_category_in_post
    post '/post', {
      title: 'Test',
      category: 'invalid-category',
      email: 'test@example.com'
    }

    assert last_response.ok?
    assert_includes last_response.body, 'Invalid category'
  end

  # Verification Tests
  def test_verify_valid_token
    id = create_listing(title: 'Unverified', verified: 0, token: 'validtoken123')

    get '/verify/validtoken123'
    assert last_response.ok?
    assert_includes last_response.body, 'Verified!'

    listing = DB.execute('SELECT * FROM listings WHERE id = ?', [id]).first
    assert_equal 1, listing['verified']
  end

  def test_verify_invalid_token
    get '/verify/nonexistenttoken'
    assert_equal 404, last_response.status
    assert_includes last_response.body, 'Invalid verification token'
  end

  def test_verified_listing_appears
    id = create_listing(title: 'Newly Verified', verified: 0, token: 'verifytoken')

    # Before verification - should not appear on homepage
    get '/'
    refute_includes last_response.body, 'Newly Verified'

    # Verify
    get '/verify/verifytoken'
    assert last_response.ok?

    # After verification - should appear on homepage
    get '/'
    assert_includes last_response.body, 'Newly Verified'
  end

  # Listing Detail Tests
  def test_listing_detail_loads
    id = create_listing(title: 'Detailed Listing', description: 'Full description here', verified: 1)

    get "/listing/#{id}"
    assert last_response.ok?
    assert_includes last_response.body, 'Detailed Listing'
    assert_includes last_response.body, 'Full description here'
  end

  def test_unverified_listing_not_accessible
    id = create_listing(title: 'Hidden Listing', verified: 0)

    get "/listing/#{id}"
    assert_equal 404, last_response.status
    assert_includes last_response.body, 'Listing not found'
  end

  def test_nonexistent_listing_returns_404
    get '/listing/99999'
    assert_equal 404, last_response.status
    assert_includes last_response.body, 'Listing not found'
  end

  # Search Tests
  def test_search_finds_matching
    create_listing(title: 'Ruby Developer Position', verified: 1)
    create_listing(title: 'Python Developer Position', verified: 1)

    get '/search', { q: 'Ruby' }
    assert last_response.ok?
    assert_includes last_response.body, 'Ruby Developer Position'
    refute_includes last_response.body, 'Python Developer Position'
  end

  def test_search_finds_in_description
    create_listing(title: 'Developer Job', description: 'Must know Ruby on Rails', verified: 1)

    get '/search', { q: 'Rails' }
    assert last_response.ok?
    assert_includes last_response.body, 'Developer Job'
  end

  def test_search_only_verified
    create_listing(title: 'Verified Ruby Job', verified: 1)
    create_listing(title: 'Unverified Ruby Job', verified: 0)

    get '/search', { q: 'Ruby' }
    assert last_response.ok?
    assert_includes last_response.body, 'Verified Ruby Job'
    refute_includes last_response.body, 'Unverified Ruby Job'
  end

  def test_search_empty_query
    create_listing(title: 'First Listing', verified: 1)
    create_listing(title: 'Second Listing', verified: 1)

    get '/search', { q: '' }
    assert last_response.ok?
    assert_includes last_response.body, 'First Listing'
    assert_includes last_response.body, 'Second Listing'
  end

  def test_search_no_results
    create_listing(title: 'Some Listing', verified: 1)

    get '/search', { q: 'nonexistent' }
    assert last_response.ok?
    assert_includes last_response.body, 'No listings found'
  end

  def test_search_page_loads_without_query
    get '/search'
    assert last_response.ok?
    assert_includes last_response.body, 'Search Listings'
  end

  # Delete Tests
  def test_delete_with_valid_token
    id = create_listing(title: 'To Be Deleted', token: 'deletetoken', verified: 1)

    # Verify listing exists
    listing = DB.execute('SELECT * FROM listings WHERE id = ?', [id]).first
    refute_nil listing

    get "/delete/#{id}/deletetoken"
    assert last_response.ok?
    assert_includes last_response.body, 'Listing Deleted'

    # Verify listing is gone
    listing = DB.execute('SELECT * FROM listings WHERE id = ?', [id]).first
    assert_nil listing
  end

  def test_delete_invalid_token
    id = create_listing(title: 'Protected Listing', token: 'realtoken', verified: 1)

    get "/delete/#{id}/wrongtoken"
    assert_equal 404, last_response.status
    assert_includes last_response.body, 'Invalid listing or token'

    # Verify listing still exists
    listing = DB.execute('SELECT * FROM listings WHERE id = ?', [id]).first
    refute_nil listing
  end

  def test_delete_nonexistent_listing
    get '/delete/99999/anytoken'
    assert_equal 404, last_response.status
    assert_includes last_response.body, 'Invalid listing or token'
  end

  # Integration Tests
  def test_full_posting_flow
    # Step 1: Load post form
    get '/post'
    assert last_response.ok?

    # Step 2: Submit new listing
    post '/post', {
      title: 'Integration Test Listing',
      description: 'Testing the full flow',
      category: 'community',
      price: '',
      email: 'integration@test.com',
      location: 'Brasilia, DF'
    }
    assert last_response.ok?

    # Extract token from response
    assert_match %r{/verify/([a-f0-9]+)}, last_response.body
    token = last_response.body.match(%r{/verify/([a-f0-9]+)})[1]

    # Step 3: Listing should not be visible yet
    get '/'
    refute_includes last_response.body, 'Integration Test Listing'

    # Step 4: Verify the listing
    get "/verify/#{token}"
    assert last_response.ok?

    # Step 5: Listing should now be visible
    get '/'
    assert_includes last_response.body, 'Integration Test Listing'

    # Step 6: Can view listing detail
    listing = DB.execute('SELECT * FROM listings WHERE title = ?', ['Integration Test Listing']).first
    get "/listing/#{listing['id']}"
    assert last_response.ok?
    assert_includes last_response.body, 'Integration Test Listing'
    assert_includes last_response.body, 'Testing the full flow'
  end

  def test_html_escaping
    create_listing(title: '<script>alert("xss")</script>', verified: 1)

    get '/'
    assert last_response.ok?
    refute_includes last_response.body, '<script>alert'
    assert_includes last_response.body, '&lt;script&gt;'
  end
end

# Cleanup test database after all tests
Minitest.after_run do
  FileUtils.rm_f(TEST_DB_PATH)
end
