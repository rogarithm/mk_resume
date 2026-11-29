module MkResume
  class FormattingConfig
    FONT_SIZE = {:heading => 9.5, :body => 9.5, :detail => 9}
    LINE_HEIGHT = 1.45

    # 노드 타입별 기본 스타일
    # bullet, indent_pt, space_before, rule_above, line_spacing_pt는 Prawn에 넘기지 않고
    # DocumentWriter가 따로 처리하는 스타일 전용 키다
    BASE = {
      # 섹션 방식에서 파일명으로 만드는 자동 섹션 제목
      :heading => {
        size: FONT_SIZE[:heading],
        style: :bold,
        leading: LINE_HEIGHT * FONT_SIZE[:heading]
      },
      :h1 => {
        size: 13,
        style: :bold,
        leading: 6,
        indent_paragraphs: 0,
        line_spacing_pt: 5
      },
      :h2 => {
        size: 11,
        style: :bold,
        leading: 6,
        indent_paragraphs: 0,
        rule_above: true,
        space_before: 10,
        line_spacing_pt: 4
      },
      :h3 => {
        size: 10,
        style: :bold,
        leading: 6,
        indent_paragraphs: 0,
        space_before: 6,
        line_spacing_pt: 3
      },
      :h4 => {
        size: 9.5,
        style: :bold,
        color: "444444",
        leading: 6,
        indent_paragraphs: 0,
        line_spacing_pt: 2
      },
      :bold => {
        size: FONT_SIZE[:body],
        style: :bold,
        leading: 6,
        indent_paragraphs: 0,
        line_spacing_pt: 2
      },
      :text => {
        size: FONT_SIZE[:body],
        leading: 6,
        indent_paragraphs: 0,
        line_spacing_pt: 2
      },
      :list_item => {
        size: FONT_SIZE[:body],
        leading: 4,
        indent_paragraphs: 0,
        line_spacing_pt: 2
      }
    }

    # 리스트 깊이별 덮어쓰기. 표에 없는 깊이는 마지막 값을 쓴다
    LIST_DEPTH_OVERRIDES = [
      { size: 9.5, bullet: "•", indent_pt: 0 },
      { size: 9,   bullet: "–", indent_pt: 10 },
      { size: 8.5, bullet: "·", indent_pt: 20, color: "555555" },
      { size: 8.5, bullet: "·", indent_pt: 30, color: "555555" }
    ]

    def find_font_size usage
      FONT_SIZE[usage]
    end

    # 노드 타입 기본값에 리스트 깊이별 덮어쓰기를 병합한 스타일을 돌려준다
    # 정의되지 않은 타입이면 nil
    def style_for(type, list_depth: nil)
      base = BASE[type]
      return nil if base.nil?
      return base.dup if list_depth.nil?

      override = LIST_DEPTH_OVERRIDES[list_depth] || LIST_DEPTH_OVERRIDES.last
      base.merge(override)
    end

    def markdown usage
      style_for(usage)
    end

    def method_missing(symbol, *args)
      raise FormattingConfigNotExistsError.new(
        "Formatting config for '#{symbol.to_s}' doesn't exist.
You may have forgot to add config for newly added section"
      )
    end
  end

  class FormattingConfigNotExistsError < StandardError; end
end
