module PactBroker
  module Api
    module Resources
      module PaginationMethods
        # Accepts the page/size format and the legacy pageNumber/pageSize format, and a mix of the two
        # (eg. page=2&pageSize=500). When both formats give the same parameter, page/size is used.
        def pagination_options
          page_number = request.query["page"] || request.query["pageNumber"]
          page_size = request.query["size"] || request.query["pageSize"]
          return {} unless page_number || page_size

          {
            page_number: (page_number || 1).to_i,
            page_size: (page_size || 100).to_i
          }
        end

        def default_pagination_options
          { page_number: 1, page_size: 100 }
        end
      end
    end
  end
end
