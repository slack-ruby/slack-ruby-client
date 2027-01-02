# frozen_string_literal: true
module Slack
  module Messages
    module Formatting
      class << self
        #
        # Unescape a message.
        # @see https://api.slack.com/docs/formatting
        #
        def unescape(message)
          message = message.tr('“”‘’', %(""''))
          if message.include?('<')
            message = message.gsub(/<(?<sign>[?@#!]?)(?<dt>.*?)>/) { unescape_reference(Regexp.last_match) }
          end
          message.include?('&') ? CGI.unescapeHTML(message) : message
        end

        #
        # Escape a message.
        # @see https://api.slack.com/reference/surfaces/formatting#escaping
        #
        def escape(message)
          message
            .gsub('&', '&amp;')
            .gsub('>', '&gt;')
            .gsub('<', '&lt;')
        end

        #
        # Format a DateTime or Time object as a date and time in a Slack message
        # @see https://api.slack.com/reference/surfaces/formatting#date-formatting
        #
        def date(time, format: '{date_num} {time_secs}', link: nil, text: nil)
          timestamp = time.respond_to?(:to_i) ? time.to_i : time.to_time.to_i # DateTime has no to_i
          args = [timestamp, format, link].compact
          "<!date^#{args.join('^')}|#{text || time}>"
        end

        #
        # Embed a link to a Slack channel in a message by channel ID
        # @see https://api.slack.com/reference/surfaces/formatting#linking-channels
        #
        def channel_link(channel_id)
          "<##{channel_id}>"
        end

        #
        # Embed a link to a user in a message by user ID
        # @see https://api.slack.com/reference/surfaces/formatting#mentioning-users
        #
        def user_link(user_id)
          "<@#{user_id}>"
        end

        #
        # Embed a link to a group in a message by group ID
        # @see https://api.slack.com/reference/surfaces/formatting#mentioning-groups
        #
        def group_link(group_id)
          "<!subteam^#{group_id}>"
        end

        #
        # Embed a URL with custom link text in a message
        # @see https://api.slack.com/reference/surfaces/formatting#linking-urls
        #
        def url_link(text, url)
          "<#{url}|#{text}>"
        end

        #
        # Converts text from basic markdown into Slack's mishmash
        # @see https://api.slack.com/reference/surfaces/formatting#basic-formatting
        #
        def markdown(text)
          return text.dup unless text.include?('*') || text.include?('~~') || text.include?('](')

          if text.include?('*')
            text = text
                   .gsub(/(?<!\*)\*(?![\s*])([^*\n]+)(?<!\s)\*(?!\*)/, '_\1_') # italic
                   .gsub(/\*\*\*(.*?)\*\*\*/, '*_\1_*') # bold & italic
                   .gsub(/\*\*(.*?)\*\*/, '*\1*') # bold
          end
          text = text.gsub(/~~(.*?)~~/, '~\1~') if text.include?('~~') # strikethrough
          if text.include?('](') # links
            text = text.gsub(/\[((?:\[[^\[\]\n]*\]|[^\[\]\n])*)\]\(((?:\([^()\n]*\)|[^()\n])*|[^)\n]*)\)/, '<\2|\1>')
          end
          text
        end

        private

        def unescape_reference(match)
          dt = match[:dt]
          rhs = dt.split('|', 2).last
          case match[:sign]
          when '@', '!'
            return rhs if dt.start_with?('date^')

            # A user group label already starts with @, and a group without a label is shown by its ID.
            rhs = rhs.delete_prefix('subteam^').delete_prefix('@') if dt.start_with?('subteam^')
            "@#{rhs}"
          when '#'
            "##{rhs}"
          else
            rhs
          end
        end
      end
    end
  end
end
