class RateLimiterService
    LIMIT = 30
    WINDOW = 60

    def self.check(ip)
        key = "rate_limit:#{ip}"

        current_count = REDIS.get(key).to_i

        if current_count >= LIMIT
            ttl = REDIS.ttl(key)

            return {
                allowed: false,
                remaining: 0,
                retry_after: ttl,
                reset_at: Time.now + ttl
            }
        end

        current_count +=1

        REDIS.multi do |transaction|
            transaction.incr(key)

            transaction.expire(key, WINDOW) if current_count == 1
        end

        ttl = REDIS.ttl(key)

        {
            allowed: true,
            remaining: LIMIT - current_count,
            retry_after: ttl,
            reset_at: Time.now + ttl
        }
    end
end
