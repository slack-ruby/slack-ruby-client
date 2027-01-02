# frozen_string_literal: true
require 'spec_helper'

describe Slack::Messages::Formatting do
  subject(:formatting) do
    described_class
  end

  context '#unescape' do
    it 'plain text' do
      expect(formatting.unescape('plain text')).to eq 'plain text'
    end

    it 'decodes an HTML-encoded message' do
      expect(formatting.unescape('Hello &amp; &lt;world&gt;')).to eq 'Hello & <world>'
    end

    it 'unescapes a user reference' do
      expect(formatting.unescape('Hey <@U024BE7LH|bob>, did you see my file?')).to(
        eq('Hey @bob, did you see my file?')
      )
    end

    it 'unescapes a user reference without a name' do
      expect(formatting.unescape('<@U02BEFY4U> ^^^')).to eq '@U02BEFY4U ^^^'
    end

    it 'unescapes a URL without text' do
      expect(formatting.unescape('This message contains a URL <http://foo.com/>')).to(
        eq('This message contains a URL http://foo.com/')
      )
    end

    it 'unescapes a URL with text' do
      expect(formatting.unescape('So does this one: <http://www.foo.com|www.foo.com>')).to(
        eq('So does this one: www.foo.com')
      )
    end

    it 'removes mailto' do
      expect(formatting.unescape('<mailto:bob@example.com|Bob>')).to eq 'Bob'
    end

    it 'unlinkifies references' do
      expect(
        formatting.unescape('Hello <@U123|bob>, say hi to <!everyone> in <#C1234|general>')
      ).to(
        eq('Hello @bob, say hi to @everyone in #general')
      )
    end

    it 'unescapes a date to its fallback text' do
      date = formatting.date(Time.at(1392734382), format: '{date_short}', link: 'https://example.com/', text: 'Feb 18, 2014')
      expect(formatting.unescape("Due #{date}")).to eq 'Due Feb 18, 2014'
    end

    it 'unescapes a user group to its name' do
      expect(formatting.unescape('Hello <!subteam^S1|group>')).to eq 'Hello @group'
    end

    it 'does not double the @ of a user group handle' do
      expect(formatting.unescape('Hello <!subteam^S1|@group>')).to eq 'Hello @group'
    end

    it 'unescapes a user group without a name to its ID' do
      expect(formatting.unescape("Hello #{formatting.group_link('SAZ94GDB8')}")).to eq 'Hello @SAZ94GDB8'
    end

    it 'keeps an @ that belongs to the text of a user or date reference' do
      expect(formatting.unescape('<@U1|@bob> <!date^1392734382^{date}|@ noon>')).to eq '@@bob @ noon'
    end

    it 'can handle a lone &gt;' do
      expect(formatting.unescape('Hello <@U123|bob> &gt; file.txt')).to eq 'Hello @bob > file.txt'
    end

    it 'unescapes a double smart quote' do
      expect(formatting.unescape('“hello”')).to eq '"hello"'
    end

    it 'unescapes a single smart quote' do
      expect(formatting.unescape('‘hello’')).to eq "'hello'"
    end
  end

  context '#escape' do
    it 'plain text' do
      expect(formatting.escape('plain text')).to eq 'plain text'
    end

    it 'escapes a message' do
      expect(formatting.escape('Hello & <world>')).to eq 'Hello &amp; &lt;world&gt;'
    end
  end

  context '#date' do
    let(:timestamp) { -2955646679 }
    let(:time) { Time.at(timestamp) }
    let(:custom_format) { '{date_short}' }
    let(:optional_link) { 'https://www.timeanddate.com/worldclock/fixedtime.html?year=1876&month=5&day=4&hour=03&min=02&sec=01' }
    let(:fallback_text) { 'a long, long time ago' }

    it 'formats a timestamp' do
      expect(formatting.date(time)).to eq "<!date^#{timestamp}^{date_num} {time_secs}|#{time}>"
    end

    it 'formats a DateTime' do
      date_time = DateTime.new(2023, 6, 30, 18, 39, 46)
      expect(formatting.date(date_time)).to eq "<!date^1688150386^{date_num} {time_secs}|#{date_time}>"
    end

    it 'formats an Integer' do
      expect(formatting.date(1_688_150_386)).to eq '<!date^1688150386^{date_num} {time_secs}|1688150386>'
    end

    it 'can use custom format' do
      expect(formatting.date(time, format: custom_format)).to eq "<!date^#{timestamp}^#{custom_format}|#{time}>"
    end

    it 'can add a custom link' do
      expect(formatting.date(time,
                             link: optional_link)).to eq "<!date^#{timestamp}^{date_num} {time_secs}^#{optional_link}|#{time}>"
    end

    it 'can add custom fallback text' do
      expect(formatting.date(time, text: fallback_text)).to eq "<!date^#{timestamp}^{date_num} {time_secs}|#{fallback_text}>"
    end
  end

  context '#channel_link' do
    let(:channel_id) { 'C0000000001' }

    it 'links to a channel by its ID' do
      expect(formatting.channel_link(channel_id)).to eq "<##{channel_id}>"
    end
  end

  context '#user_link' do
    let(:user_id) { 'U0000000001' }

    it 'links to a user by its ID' do
      expect(formatting.user_link(user_id)).to eq "<@#{user_id}>"
    end
  end

  context '#group_link' do
    let(:group_id) { 'S0000000001' }

    it 'links to a group by its ID' do
      expect(formatting.group_link(group_id)).to eq "<!subteam^#{group_id}>"
    end
  end

  context '#url_link' do
    let(:text) { 'super cool website' }
    let(:url) { 'https://theuselessweb.site/' }

    it 'formats a URL with custom link text' do
      expect(formatting.url_link(text, url)).to eq "<#{url}|#{text}>"
    end
  end

  context '#markdown' do
    it 'formats markdown bold' do
      expect(formatting.markdown('**Le bold**')).to eq '*Le bold*'
    end

    it 'formats markdown italic' do
      expect(formatting.markdown("*L'italic*")).to eq "_L'italic_"
    end

    it 'formats markdown bold and italic' do
      expect(formatting.markdown('***Le bold italic***')).to eq '*_Le bold italic_*'
    end

    it 'formats markdown strikethrough' do
      expect(formatting.markdown('~~Le strikethrough~~')).to eq '~Le strikethrough~'
    end

    it 'formats markdown links' do
      expect(formatting.markdown('[Le link](https://theuselessweb.site)')).to eq '<https://theuselessweb.site|Le link>'
    end

    it 'formats a link with parentheses in its URL' do
      expect(formatting.markdown('see [Ruby](https://en.wikipedia.org/wiki/Ruby_(programming_language)).')).to(
        eq('see <https://en.wikipedia.org/wiki/Ruby_(programming_language)|Ruby>.')
      )
    end

    it 'formats the link after one with an unclosed parenthesis in its URL' do
      expect(formatting.markdown('[a](https://example.com/a_(b) and [c](https://example.com/c)')).to(
        eq('<https://example.com/a_(b|a> and <https://example.com/c|c>')
      )
    end

    it 'formats a link after other brackets' do
      expect(formatting.markdown('- [ ] Read [the docs](https://example.com)')).to(
        eq('- [ ] Read <https://example.com|the docs>')
      )
    end

    it 'formats a link with brackets in its text' do
      expect(formatting.markdown('[Fix [#12] now](https://example.com)')).to eq '<https://example.com|Fix [#12] now>'
    end

    it 'formats nested markdown' do
      expect(formatting.markdown('**[Le **bold and ~~struckout with *italic*~~** link](https://theuselessweb.site)**')).to(
        eq '*<https://theuselessweb.site|Le *bold and ~struckout with _italic_~* link>*'
      )
    end

    it "doesn't treat list items as text formatting" do
      msg = <<~MSG
        Une liste:

        * Article 1
        * Article 2
        * Article 3
      MSG

      expect(formatting.markdown(msg)).to eq msg
    end

    it 'formats italics inside a list item' do
      expect(formatting.markdown('* Article *un*')).to eq '* Article _un_'
    end

    it "doesn't treat asterisks surrounded by spaces as text formatting" do
      expect(formatting.markdown('2 * 3 * 4 = 24')).to eq '2 * 3 * 4 = 24'
    end

    it "doesn't format other markdown" do
      expect(formatting.markdown('## A heading\n_Italics_\n`code`')).to eq '## A heading\n_Italics_\n`code`'
    end
  end

  context 'fast paths' do
    # The implementations before fast paths skipped passes whose trigger characters are absent.
    let(:reference) do
      Module.new do
        def self.unescape(message)
          CGI.unescapeHTML(message.gsub(/[“”]/, '"').gsub(/[‘’]/, "'").gsub(/<(?<sign>[?@#!]?)(?<dt>.*?)>/) do
            sign = Regexp.last_match[:sign]
            rhs = Regexp.last_match[:dt].split('|', 2).last
            case sign
            when '@', '!' then "@#{rhs}"
            when '#' then "##{rhs}"
            else rhs
            end
          end)
        end

        def self.markdown(text)
          text
            .gsub(/(?<!\*)\*(?![\s*])([^*\n]+)(?<!\s)\*(?!\*)/, '_\1_')
            .gsub(/\*\*\*(.*?)\*\*\*/, '*_\1_*')
            .gsub(/\*\*(.*?)\*\*/, '*\1*')
            .gsub(/~~(.*?)~~/, '~\1~')
            .gsub(/\[((?:\[[^\[\]\n]*\]|[^\[\]\n])*)\]\(((?:\([^()\n]*\)|[^()\n])*|[^)\n]*)\)/, '<\2|\1>')
        end
      end
    end

    let(:samples) do
      tokens = ['a', ' ', "\n", '*', '**', '~', '~~', '[', ']', '(', ')', '](', '<', '>', '|', '@', '#', '!', '?',
                '&', '&amp;', '&lt;', '&gt;', '&#39;', '“', '”', '‘', '’', 'U123', 'http://x.com']
      random = Random.new(42)
      Array.new(2_000) { Array.new(random.rand(0..12)) { tokens.sample(random: random) }.join }
    end

    it 'unescapes like the reference implementation' do
      samples.each do |sample|
        expect(formatting.unescape(sample)).to eq(reference.unescape(sample)), sample.inspect
      end
    end

    it 'converts markdown like the reference implementation' do
      samples.each do |sample|
        expect(formatting.markdown(sample)).to eq(reference.markdown(sample)), sample.inspect
      end
    end

    it 'returns new, unfrozen strings without changing frozen inputs' do
      ['plain text', '“quoted”', '<@U1|bob>', '&amp;', '*italic*', 'no markup'].map(&:freeze).each do |input|
        [formatting.unescape(input), formatting.markdown(input)].each do |result|
          expect(result).not_to be_frozen
          expect(result).not_to equal(input)
        end
      end
    end
  end
end
