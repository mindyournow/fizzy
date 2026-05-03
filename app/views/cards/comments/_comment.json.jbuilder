json.cache! comment do
  json.(comment, :id)

  json.created_at comment.created_at.utc
  json.updated_at comment.updated_at.utc

  json.body do
    json.plain_text comment.body.to_plain_text
    json.html comment.body.to_s
  end

  json.creator comment.creator, partial: "users/user", as: :user

  json.card do
    json.id comment.card_id
    json.url card_url(comment.card)
  end

  # MIN-846: Include parsed mentions for Kaia integration
  mentions = comment.card.board.users.map { |u| [u.name.downcase, u] }.to_h
  json.mentions comment.body.to_plain_text.scan(/@(\w+)/).filter_map do |match|
    user = mentions[match[0].downcase]
    next unless user
    {
      user_id: user.id,
      username: user.name,
      position: comment.body.to_plain_text.index("@#{match[0]}")
    }
  end

  json.reactions_url card_comment_reactions_url(comment.card, comment)
  json.url card_comment_url(comment.card, comment)
end
