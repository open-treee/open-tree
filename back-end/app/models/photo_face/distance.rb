# frozen_string_literal: true

class PhotoFace
  module Distance
    module_function

    def nearest(numbers, examples, limit)
      best = (limit * DESCRIPTOR_SCALE)**2
      found = nil
      examples.each_with_index do |example, index|
        sum = squared(numbers, example, best)
        next if sum > best

        best = sum
        found = index
      end
      found && [Math.sqrt(best) / DESCRIPTOR_SCALE, found]
    end

    def squared(first, second, limit)
      sum = 0
      index = 0
      while index < DESCRIPTOR_SIZE && sum <= limit
        difference = first[index] - second[index]
        sum += difference * difference
        index += 1
      end
      sum
    end
  end
end
