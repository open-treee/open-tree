# frozen_string_literal: true

%w[
  application/msword
  application/vnd.openxmlformats-officedocument.wordprocessingml.document
  application/vnd.openxmlformats-officedocument.spreadsheetml.sheet
].each { |type| Marcel::MimeType.extend type, parents: 'application/x-ole-storage' }
