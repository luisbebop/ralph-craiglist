# frozen_string_literal: true

require 'sinatra'
require 'sqlite3'
require 'securerandom'

# Configuration
set :port, 4567
enable :sessions

# Database setup
DB = SQLite3::Database.new('ralph.db')
DB.results_as_hash = true

DB.execute <<-SQL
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

# Constants
CATEGORIES = %w[community housing jobs for-sale services gigs].freeze

# Helper methods
helpers do
  def generate_token
    SecureRandom.hex(16)
  end

  def time_ago(datetime)
    return 'unknown' unless datetime

    seconds = Time.now - Time.parse(datetime.to_s)

    case seconds
    when 0..59 then "#{seconds.to_i} seconds ago"
    when 60..3599 then "#{(seconds / 60).to_i} minutes ago"
    when 3600..86399 then "#{(seconds / 3600).to_i} hours ago"
    when 86400..604799 then "#{(seconds / 86400).to_i} days ago"
    else "#{(seconds / 604800).to_i} weeks ago"
    end
  end

  def format_category(cat)
    cat.gsub('-', ' ')
  end

  def h(text)
    Rack::Utils.escape_html(text.to_s)
  end
end

# Routes

# Homepage
get '/' do
  @listings = DB.execute(
    'SELECT * FROM listings WHERE verified = 1 ORDER BY created_at DESC LIMIT 10'
  )
  erb :index
end

# Category page
get '/category/:name' do
  @category = params[:name]
  halt 404, 'Category not found' unless CATEGORIES.include?(@category)

  @listings = DB.execute(
    'SELECT * FROM listings WHERE category = ? AND verified = 1 ORDER BY created_at DESC',
    [@category]
  )
  erb :category
end

# Post form
get '/post' do
  erb :post
end

# Create listing
post '/post' do
  title = params[:title]&.strip
  email = params[:email]&.strip
  category = params[:category]

  if title.nil? || title.empty? || email.nil? || email.empty?
    @error = 'Title and email are required'
    return erb(:post)
  end

  unless CATEGORIES.include?(category)
    @error = 'Invalid category'
    return erb(:post)
  end

  token = generate_token

  DB.execute(
    'INSERT INTO listings (title, description, category, price, email, location, token) VALUES (?, ?, ?, ?, ?, ?, ?)',
    [
      title,
      params[:description]&.strip,
      category,
      params[:price]&.strip,
      email,
      params[:location]&.strip,
      token
    ]
  )

  @listing_id = DB.last_insert_row_id
  @token = token
  erb :posted
end

# Verify listing
get '/verify/:token' do
  result = DB.execute('SELECT * FROM listings WHERE token = ?', [params[:token]])

  if result.empty?
    halt 404, 'Invalid verification token'
  end

  DB.execute('UPDATE listings SET verified = 1 WHERE token = ?', [params[:token]])
  @listing = result.first
  erb :verified
end

# View single listing
get '/listing/:id' do
  @listing = DB.execute(
    'SELECT * FROM listings WHERE id = ? AND verified = 1',
    [params[:id]]
  ).first

  halt 404, 'Listing not found' unless @listing
  erb :listing
end

# Search
get '/search' do
  query = params[:q]&.strip

  if query.nil? || query.empty?
    @listings = DB.execute(
      'SELECT * FROM listings WHERE verified = 1 ORDER BY created_at DESC'
    )
  else
    @listings = DB.execute(
      'SELECT * FROM listings WHERE verified = 1 AND (title LIKE ? OR description LIKE ?) ORDER BY created_at DESC',
      ["%#{query}%", "%#{query}%"]
    )
  end

  @query = query
  erb :search
end

# Delete listing
get '/delete/:id/:token' do
  result = DB.execute(
    'SELECT * FROM listings WHERE id = ? AND token = ?',
    [params[:id], params[:token]]
  )

  if result.empty?
    halt 404, 'Invalid listing or token'
  end

  DB.execute('DELETE FROM listings WHERE id = ? AND token = ?', [params[:id], params[:token]])
  erb :deleted
end

__END__

@@layout
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>ralph - classifieds</title>
  <style>
    body {
      font-family: Arial, sans-serif;
      background: #fff;
      color: #000;
      margin: 0;
      padding: 20px;
      font-size: 14px;
    }
    a { color: #00c; }
    a:visited { color: #609; }
    h1 { font-size: 24px; margin: 0 0 10px 0; }
    h2 { font-size: 18px; margin: 20px 0 10px 0; }
    .header {
      border-bottom: 1px solid #ccc;
      padding-bottom: 10px;
      margin-bottom: 20px;
    }
    .header a { margin-right: 15px; text-decoration: none; }
    .categories {
      display: flex;
      flex-wrap: wrap;
      gap: 10px;
      margin: 20px 0;
    }
    .categories a {
      display: block;
      padding: 10px 20px;
      background: #f0f0f0;
      text-decoration: none;
      border: 1px solid #ccc;
    }
    .categories a:hover { background: #e0e0e0; }
    .listing-item {
      padding: 8px 0;
      border-bottom: 1px solid #eee;
    }
    .listing-item .title { font-weight: bold; }
    .listing-item .meta { color: #666; font-size: 12px; }
    .form-group { margin: 15px 0; }
    .form-group label { display: block; margin-bottom: 5px; font-weight: bold; }
    .form-group input, .form-group textarea, .form-group select {
      width: 100%;
      max-width: 400px;
      padding: 8px;
      border: 1px solid #ccc;
      font-size: 14px;
    }
    .form-group textarea { height: 150px; }
    button {
      background: #00c;
      color: #fff;
      border: none;
      padding: 10px 20px;
      cursor: pointer;
      font-size: 14px;
    }
    button:hover { background: #009; }
    .error { color: #c00; margin: 10px 0; }
    .success { color: #0a0; margin: 10px 0; }
    .verification-link {
      background: #ffe;
      border: 1px solid #cc0;
      padding: 15px;
      margin: 20px 0;
      word-break: break-all;
    }
    .detail-section { margin: 20px 0; }
    .detail-section h3 { margin: 0 0 5px 0; font-size: 14px; color: #666; }
    .price { color: #090; font-weight: bold; font-size: 18px; }
    .search-box { margin: 20px 0; }
    .search-box input[type="text"] { width: 300px; padding: 8px; }
  </style>
</head>
<body>
  <div class="header">
    <h1><a href="/" style="text-decoration: none; color: #609;">ralph</a></h1>
    <a href="/">home</a>
    <a href="/post">post ad</a>
    <a href="/search">search</a>
  </div>
  <%= yield %>
</body>
</html>

@@index
<h2>categories</h2>
<div class="categories">
  <% CATEGORIES.each do |cat| %>
    <a href="/category/<%= cat %>"><%= format_category(cat) %></a>
  <% end %>
</div>

<h2>recent listings</h2>
<% if @listings.empty? %>
  <p>No listings yet. <a href="/post">Post the first one!</a></p>
<% else %>
  <% @listings.each do |listing| %>
    <div class="listing-item">
      <a href="/listing/<%= listing['id'] %>" class="title"><%= h(listing['title']) %></a>
      <% if listing['price'] && !listing['price'].empty? %>
        - <span class="price"><%= h(listing['price']) %></span>
      <% end %>
      <div class="meta">
        <%= format_category(listing['category']) %> |
        <%= h(listing['location']) %> |
        <%= time_ago(listing['created_at']) %>
      </div>
    </div>
  <% end %>
<% end %>

@@category
<h2><%= format_category(@category) %></h2>
<p><a href="/">&laquo; back to categories</a></p>

<% if @listings.empty? %>
  <p>No listings in this category yet. <a href="/post">Post one!</a></p>
<% else %>
  <% @listings.each do |listing| %>
    <div class="listing-item">
      <a href="/listing/<%= listing['id'] %>" class="title"><%= h(listing['title']) %></a>
      <% if listing['price'] && !listing['price'].empty? %>
        - <span class="price"><%= h(listing['price']) %></span>
      <% end %>
      <div class="meta">
        <%= h(listing['location']) %> |
        <%= time_ago(listing['created_at']) %>
      </div>
    </div>
  <% end %>
<% end %>

@@listing
<p><a href="/">&laquo; back to home</a> | <a href="/category/<%= @listing['category'] %>">&laquo; back to <%= format_category(@listing['category']) %></a></p>

<h2><%= h(@listing['title']) %></h2>

<% if @listing['price'] && !@listing['price'].empty? %>
  <p class="price"><%= h(@listing['price']) %></p>
<% end %>

<div class="detail-section">
  <h3>Description</h3>
  <p><%= h(@listing['description']) %></p>
</div>

<div class="detail-section">
  <h3>Location</h3>
  <p><%= h(@listing['location']) %></p>
</div>

<div class="detail-section">
  <h3>Contact</h3>
  <p><a href="mailto:<%= h(@listing['email']) %>"><%= h(@listing['email']) %></a></p>
</div>

<div class="detail-section">
  <h3>Posted</h3>
  <p><%= time_ago(@listing['created_at']) %></p>
</div>

@@post
<h2>Post a New Listing</h2>

<% if @error %>
  <p class="error"><%= @error %></p>
<% end %>

<form method="POST" action="/post">
  <div class="form-group">
    <label for="title">Title *</label>
    <input type="text" name="title" id="title" required>
  </div>

  <div class="form-group">
    <label for="category">Category *</label>
    <select name="category" id="category" required>
      <% CATEGORIES.each do |cat| %>
        <option value="<%= cat %>"><%= format_category(cat) %></option>
      <% end %>
    </select>
  </div>

  <div class="form-group">
    <label for="description">Description</label>
    <textarea name="description" id="description"></textarea>
  </div>

  <div class="form-group">
    <label for="price">Price (optional)</label>
    <input type="text" name="price" id="price" placeholder="e.g., R$ 100">
  </div>

  <div class="form-group">
    <label for="location">Location</label>
    <input type="text" name="location" id="location" placeholder="e.g., São Paulo, SP">
  </div>

  <div class="form-group">
    <label for="email">Contact Email *</label>
    <input type="email" name="email" id="email" required>
  </div>

  <button type="submit">Post Listing</button>
</form>

@@posted
<h2>Listing Created!</h2>

<p class="success">Your listing has been created but needs to be verified.</p>

<div class="verification-link">
  <strong>Click this link to verify your listing:</strong><br><br>
  <a href="/verify/<%= @token %>">http://localhost:4567/verify/<%= @token %></a>
</div>

<p>Your listing will not appear in search results until it is verified.</p>

<p>To delete your listing later, use this link:<br>
<a href="/delete/<%= @listing_id %>/<%= @token %>">http://localhost:4567/delete/<%= @listing_id %>/<%= @token %></a></p>

@@verified
<h2>Listing Verified!</h2>

<p class="success">Your listing "<%= h(@listing['title']) %>" is now live and visible to everyone.</p>

<p><a href="/listing/<%= @listing['id'] %>">View your listing</a></p>

@@search
<h2>Search Listings</h2>

<div class="search-box">
  <form method="GET" action="/search">
    <input type="text" name="q" placeholder="Search..." value="<%= h(@query) %>">
    <button type="submit">Search</button>
  </form>
</div>

<% if @query %>
  <p>Results for "<%= h(@query) %>":</p>
<% end %>

<% if @listings.empty? %>
  <p>No listings found.</p>
<% else %>
  <% @listings.each do |listing| %>
    <div class="listing-item">
      <a href="/listing/<%= listing['id'] %>" class="title"><%= h(listing['title']) %></a>
      <% if listing['price'] && !listing['price'].empty? %>
        - <span class="price"><%= h(listing['price']) %></span>
      <% end %>
      <div class="meta">
        <%= format_category(listing['category']) %> |
        <%= h(listing['location']) %> |
        <%= time_ago(listing['created_at']) %>
      </div>
    </div>
  <% end %>
<% end %>

@@deleted
<h2>Listing Deleted</h2>

<p class="success">Your listing has been permanently deleted.</p>

<p><a href="/">Return to homepage</a></p>
