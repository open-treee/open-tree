# frozen_string_literal: true

GENERATED_PASSWORD_LENGTH = 16

if AdminUser.none?
  email = ENV.fetch('ADMIN_EMAIL', 'admin@example.com')
  password = ENV.fetch('ADMIN_PASSWORD') { SecureRandom.alphanumeric(GENERATED_PASSWORD_LENGTH) }
  AdminUser.create!(email:, password:, password_confirmation: password)
  puts "Admin user: #{email}"
  puts "Password: #{password}" unless ENV.key?('ADMIN_PASSWORD')
end

if Rails.env.development? && Person.none?
  Person.transaction do
    arthur = Person.create!(first_name: 'Arthur', last_name: 'Maple', gender: 'male', birth_date: '1931-04-12',
                            deceased: true, end_date: '2004', birth_place: 'Riverton')
    rose = Person.create!(first_name: 'Rose', last_name: 'Maple', maiden_name: 'Linden', gender: 'female',
                          birth_date: '1934-09', deceased: true, end_date: '2011')
    peter = Person.create!(first_name: 'Peter', last_name: 'Maple', gender: 'male', birth_date: '1958-02-03',
                           father: arthur, mother: rose)
    clara = Person.create!(first_name: 'Clara', last_name: 'Hazel', maiden_name: 'Maple', gender: 'female',
                           birth_date: '1961', father: arthur, mother: rose)
    helen = Person.create!(first_name: 'Helen', last_name: 'Maple', maiden_name: 'Rowan', gender: 'female',
                           birth_date: '1960-11-21')
    lucy = Person.create!(first_name: 'Lucy', last_name: 'Maple', gender: 'female', birth_date: '1986-07-30',
                          father: peter, mother: helen)
    oliver = Person.create!(first_name: 'Oliver', last_name: 'Maple', gender: 'male', birth_date: '1990-01-08',
                            father: peter, mother: helen)

    Couple.find_by!(man: arthur, woman: rose).update!(start_date: '1956')
    Couple.find_by!(man: peter, woman: helen).update!(start_date: '1984-06')
    Couple.create!(woman: clara)
    Couple.create!(woman: lucy)
    Couple.create!(man: oliver)
  end
  puts 'Added a demo family: Arthur and Rose Maple.'
end
