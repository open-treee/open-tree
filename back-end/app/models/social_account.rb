# frozen_string_literal: true

SocialAccount = Data.define(:network, :id, :url) do
  def self.from_link(link)
    from_facebook(link) || from_instagram(link) || from_odnoklassniki(link)
  end

  def self.from_facebook(link)
    id = Facebook::Profile.id_for(link)
    new('facebook', id, Facebook::Profile.url_for(link)) if id
  end

  def self.from_instagram(link)
    username = Instagram::Profile.username_for(link)
    new('instagram', username, Instagram::Profile.url_for(username)) if username
  end

  def self.from_odnoklassniki(link)
    id = Odnoklassniki::Profile.id_for(link)
    new('odnoklassniki', id, Odnoklassniki::Profile.new(link).url) if id
  end

  def key = [network, id]

  private_class_method :from_facebook, :from_instagram, :from_odnoklassniki
end

SocialAccount::NETWORKS = %w[facebook instagram odnoklassniki].freeze
SocialAccount::InvalidLink = Class.new(StandardError) do
  def message = 'Enter a profile link from Facebook, Instagram or Odnoklassniki.'
end
