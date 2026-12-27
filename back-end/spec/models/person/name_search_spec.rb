# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Person::NameSearch do
  def person(first_name, last_name = nil, **attributes)
    FactoryBot.create(:person, first_name:, last_name:, **attributes)
  end

  def names(people)
    people.map { |each| [each.first_name, each.last_name].compact.join(' ') }
  end

  describe 'people' do
    it 'matches every word in any order, ignoring case and ё' do
      person('Фёдор', 'Петров')
      person('Федор', 'Сидоров')

      expect(names(Person.name_search('петров ФЕДОР'))).to eq(['Фёдор Петров'])
    end

    it 'matches whole words, not letters inside them' do
      person('Аня')
      person('Таня')
      person('Ваня', 'Званяйко')

      expect(names(Person.name_search('Аня', prefix: true))).to eq(['Аня'])
    end

    it 'matches the start of a word only while typing' do
      person('Александр', 'Петров')

      expect(names(Person.name_search('Алекс Пет', prefix: true))).to eq(['Александр Петров'])
      expect(Person.name_search('Алекс Пет')).to be_empty
    end

    it 'ranks whole words above word starts' do
      person('Анна', 'Петрова')
      person('Иван', 'Петров')

      expect(names(Person.name_search('Петров', prefix: true))).to eq(['Иван Петров', 'Анна Петрова'])
    end

    it 'ranks first and last names above maiden names' do
      person('Анна', 'Иванова', maiden_name: 'Петрова')
      person('Анна', 'Петрова')

      expect(names(Person.name_search('Петрова'))).to eq(['Анна Петрова', 'Анна Иванова'])
    end

    it 'finds a woman by the female form of a family name saved in the male form, while typing' do
      person('Лиля', 'Иванова', maiden_name: 'Ландышев')
      person('Лиля', 'Ландышева')
      person('Лиля', 'Полянский')

      expect(names(Person.name_search('Ландышева Лиля', prefix: true))).to eq(['Лиля Ландышева', 'Лиля Иванова'])
      expect(names(Person.name_search('Иванова Лиля', prefix: true))).to eq(['Лиля Иванова'])
      expect(names(Person.name_search('Лиля Полянская', prefix: true))).to eq(['Лиля Полянский'])
      expect(names(Person.name_search('Ландышева Лиля'))).to eq(['Лиля Ландышева'])
    end

    it 'keeps first names apart from their male forms' do
      person('Марин', 'Петров')
      person('Марина', 'Петрова')

      expect(names(Person.name_search('Марина', prefix: true))).to eq(['Марина Петрова'])
    end

    it 'finds a person by an added word, below someone with that name' do
      olexandr = person('Олександр', 'Журавель')
      olexandr.name_tokens.manual.create!(key: 'Саша')
      person('Саша', 'Журавель')

      expect(names(Person.name_search('Саша Журавель'))).to eq(['Саша Журавель', 'Олександр Журавель'])
    end

    it 'needs every word to match' do
      person('Анна', 'Петрова')

      expect(Person.name_search('Анна Сидорова')).to be_empty
    end

    it 'leaves out deleted people unless asked' do
      person('Анна', 'Петрова', deleted_at: Time.current)

      expect(Person.name_search('Анна')).to be_empty
      expect(names(Person.name_search('Анна', include_deleted: true))).to eq(['Анна Петрова'])
    end

    it 'keeps everyone for a query without words' do
      anna = person('Анна')

      expect(Person.name_search(' - ')).to contain_exactly(anna)
    end
  end

  describe 'couples' do
    it 'matches the words across both partners in any order' do
      family = Couple.create!(man: person('Павел', 'Иванов', gender: 'male'),
                              woman: person('Полина', 'Иванова', gender: 'female'))
      Couple.create!(woman: person('Полина', 'Петрова', gender: 'female'))

      expect(Couple.name_search('Полина Павел', prefix: true)).to eq([family])
      expect(Couple.name_search('Павел Иванов Полина Иванова family', prefix: true)).to eq([family])
    end

    it 'leaves out the names of deleted partners unless asked' do
      family = Couple.create!(man: person('Павел', 'Иванов', gender: 'male', deleted_at: Time.current),
                              woman: person('Полина', gender: 'female'))

      expect(Couple.name_search('Павел')).to be_empty
      expect(Couple.name_search('Павел', include_deleted: true)).to eq([family])
    end
  end
end
