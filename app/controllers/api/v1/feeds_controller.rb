class Api::V1::FeedsController < ApplicationController

    before_action :rate_limit!

    VALID_CATEGORIES = %w[technology health finance sports entertainment]
    def index
        category = params[:category]&.downcase
        page = params[:page].to_i > 0 ? params[:page].to_i : 1
        limit = params[:limit].to_i > 0 ? params[:limit].to_i : 10

        unless VALID_CATEGORIES.include?(category)
            return render json: { error: 'Invalid category' }, status: :bad_request
        end

        cache_key = "feed:#{category}"
        cached = true

        articles_json = REDIS.get(cache_key)

        if articles_json.present?
            articles = JSON.parse(articles_json)
        else
            cached = false
            all_articles = JSON.parse(File.read(Rails.root.join("db", "articles.json")))
            articles = all_articles.select { |a| a["category"] == category }
            REDIS.setex(cache_key, 5.minutes.to_i, articles.to_json)
        end

        total = articles.size

        paginated_articles = articles.slice((page - 1) * limit, limit) || []

        render json: {
            data: paginated_articles,
            meta: {
                total: total,
                page: page,
                limit: limit,
                cached: cached
            },
            rateLimit: {
                remainig: @rate_limit[:remaining],
                resetAt: @rate_limit[:reset_at].iso8601
            }   
        },status: :ok

    end



    private
    def rate_limit!

        result = RateLimiterService.check(request.remote_ip)


        unless result[:allowed]
            response.set_header('Retry-After', result[:retry_after])
            return render json: {error: 'Rate limit exceeded. Try again later.'}, status: :too_many_requests
        end
        @rate_limit = result
    end
end