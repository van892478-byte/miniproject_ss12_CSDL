CREATE DATABASE Session012; 
USE Session012; 

CREATE TABLE Users(
	user_id INT PRIMARY KEY  AUTO_INCREMENT , 
	username VARCHAR(50) NOT NULL  UNIQUE , 
	password VARCHAR(255) NOT NULL , 
	email VARCHAR(100) UNIQUE NOT NULL , 
	created_at DATETIME DEFAULT CURRENT_TIMESTAMP 
); 

CREATE TABLE Posts(
	post_id INT PRIMARY KEY  AUTO_INCREMENT , 
	user_id INT , 
	content TEXT NOT NULL , 
	created_at DATETIME DEFAULT CURRENT_TIMESTAMP , 
    FOREIGN KEY (user_id) REFERENCES Users(user_id) 
); 

CREATE TABLE Comments(
	comment_id INT PRIMARY KEY  AUTO_INCREMENT , 
	post_id INT , 
	user_id INT , 
	content TEXT NOT NULL , 
	created_at  DATETIME DEFAULT CURRENT_TIMESTAMP , 
    FOREIGN KEY (user_id) REFERENCES Users(user_id), 
    FOREIGN KEY (post_id) REFERENCES Posts(post_id)
); 

CREATE TABLE Friends (
    user_id INT,
    friend_id INT,
    status VARCHAR(20),

    -- Khóa chính kép
    PRIMARY KEY (user_id, friend_id),

    -- Khóa ngoại
    FOREIGN KEY (user_id) REFERENCES Users(user_id),
    FOREIGN KEY (friend_id) REFERENCES Users(user_id),

    -- Ràng buộc logic
    CHECK (status IN ('pending', 'accepted')),
    CHECK (user_id != friend_id)
);

CREATE TABLE Likes(
	user_id INT , 
	post_id INT , 
    PRIMARY KEY (user_id , post_id) , 
    FOREIGN KEY (user_id) REFERENCES Users(user_id),
    FOREIGN KEY (post_id) REFERENCES Posts(post_id)
); 
-- THÊM DỮ LIỆU MẪU 
-- DỮ LIỆU MẪU CHO BẢNG Users
INSERT INTO Users(username, password, email)
VALUES
('longta', '123456', 'longta@gmail.com'),
('minhtran', '123456', 'minhtran@gmail.com'),
('hoangpham', '123456', 'hoangpham@gmail.com'),
('ngocanh', '123456', 'ngocanh@gmail.com'),
('tuanle', '123456', 'tuanle@gmail.com');



-- DỮ LIỆU MẪU CHO BẢNG Posts
INSERT INTO Posts(user_id, content)
VALUES
(1, 'Hôm nay trời đẹp quá!'),
(2, 'Đang học MySQL Stored Procedure'),
(3, 'Cuối tuần đi chơi thôi'),
(1, 'Mình thích lập trình backend'),
(4, 'Hello mọi người!');



-- DỮ LIỆU MẪU CHO BẢNG Comments
INSERT INTO Comments(post_id, user_id, content)
VALUES
(1, 2, 'Đúng rồi đó'),
(1, 3, 'Thời tiết rất dễ chịu'),
(2, 1, 'Học tới đâu rồi?'),
(2, 4, 'Procedure hơi khó'),
(3, 5, 'Cho mình đi với'),
(4, 2, 'Backend rất thú vị'),
(5, 1, 'Chào bạn nha');



-- DỮ LIỆU MẪU CHO BẢNG Friends
INSERT INTO Friends(user_id, friend_id, status)
VALUES
(1, 2, 'accepted'),
(1, 3, 'pending'),
(2, 3, 'accepted'),
(3, 4, 'accepted'),
(4, 5, 'pending');



-- DỮ LIỆU MẪU CHO BẢNG Likes
INSERT INTO Likes(user_id, post_id)
VALUES
(1, 2),
(2, 1),
(3, 1),
(4, 2),
(5, 3),
(2, 4),
(3, 4),
(1, 5);


-- 4. YÊU CẦU CHỨC NĂNG (FUNCTIONAL REQUIREMENTS)
-- REQ-01: Hiển thị hồ sơ người dùng an toàn
	CREATE VIEW vw_UserInfo AS 
    SELECT 
		user_id, username, email, created_at 
	FROM Users ; 
    SELECT * FROM vw_UserInfo ; 
-- REQ-02: Báo cáo tương tác bài viết
	CREATE VIEW vw_PostStatistics AS 
	SELECT 
		p.post_id , 
        p.content ,
        u.username ,
        COUNT(DISTINCT l.user_id) AS total_likes,
		COUNT(DISTINCT c.comment_id) AS total_comments
	FROM Posts p
    JOIN Users u ON p.user_id = u.user_id 
    LEFT JOIN Likes l ON p.post_id = l.post_id
	LEFT JOIN Comments c ON p.post_id = c.post_id
	GROUP BY p.post_id, p.content, u.username;
    
    SELECT * FROM vw_PostStatistics;
-- 4.2 Xử lý Nghiệp vụ (Stored Procedures)
-- REQ-03: Đăng ký người dùng mới (sp_AddUser)
DELIMITER // 
 CREATE PROCEDURE sp_AddUser(IN  p_username VARCHAR(100) , p_password  VARCHAR(255), p_email VARCHAR(100)) 
	BEGIN 
		IF EXISTS(
			SELECT 1 FROM Users WHERE email = p_email
        ) THEN SELECT 'Email đã được sử dụng' AS message ; 
        ELSE 
			INSERT INTO Users(username, password, email)
			VALUES (p_username, p_password, p_email);
            
            SELECT 'Đăng ký thành công' AS message;
            
            END IF ; 
    END // 
DELIMITER ; 

-- KIỂM THỬ 
	CALL sp_AddUser(
    'namtran',
    '123456',
    'nam@gmail.com'
); -- THÊM THÀNH CÔNG 

	CALL sp_AddUser(
    'user_test',
    'abcdef',
    'longta@gmail.com'
); -- EMAIL ĐÃ TỒN TẠI THÔNG BÁO LỖI 

-- REQ-04: Đăng bài viết mới (sp_CreatePost)
DELIMITER // 
CREATE PROCEDURE sp_CreatePost (IN p_user_id INT,
		IN p_content TEXT,
		OUT p_post_id INT ) 
	BEGIN 
		-- THÊM BÀI VIẾT MỚI 
			INSERT INTO Posts(user_id, content)
            VALUES (p_user_id, p_content);
            
            SET p_post_id = LAST_INSERT_ID();
    END //
DELIMITER ; 
-- Tạo biến nhận OUT
SET @new_post_id = 0;
-- Gọi procedure
CALL sp_CreatePost(
    1,
    'Đây là bài viết mới từ stored procedure',
    @new_post_id
);
-- Xem mã bài viết vừa tạo
SELECT @new_post_id AS post_id_moi;    

SELECT * FROM Posts;

-- REQ-05: Lấy danh sách bạn bè phân trang 
DELIMITER //

CREATE PROCEDURE sp_GetFriends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT 
        u.user_id,
        u.username,
        u.email,
        u.created_at
    FROM Friends f
    INNER JOIN Users u 
        ON u.user_id = f.friend_id
    WHERE f.user_id = p_user_id
        AND f.status = 'accepted'
    LIMIT p_limit OFFSET p_offset;
END //

DELIMITER ; 

SET @p_limit = 2 ; 
SET @p_offset = 1 ; 

CALL sp_GetFriends(1, @p_limit,@p_offset); 

-- 5. YÊU CẦU PHI CHỨC NĂNG (NON-FUNCTIONAL REQUIREMENTS)
-- 5.1 Hiệu năng truy vấn (Performance)
-- REQ-06: Tối ưu hóa Newsfeed
CREATE INDEX idx_post_created_at ON Posts(created_at ) ; 
-- 5.2 Toàn vẹn dữ liệu (Data Integrity)
-- REQ-07: Xóa dữ liệu phân tầng (Cascade Delete)


-- Xóa khóa ngoại cũ
ALTER TABLE Posts
DROP FOREIGN KEY posts_ibfk_1;

-- Thêm lại với ON DELETE CASCADE
ALTER TABLE Posts
ADD CONSTRAINT fk_posts_users
FOREIGN KEY (user_id)
REFERENCES Users(user_id)
ON DELETE CASCADE;

-- Xóa khóa ngoại cũ
ALTER TABLE Comments
DROP FOREIGN KEY comments_ibfk_1,
DROP FOREIGN KEY comments_ibfk_2;

-- Thêm lại với CASCADE
ALTER TABLE Comments
ADD CONSTRAINT fk_comments_posts
FOREIGN KEY (post_id)
REFERENCES Posts(post_id)
ON DELETE CASCADE,

ADD CONSTRAINT fk_comments_users
FOREIGN KEY (user_id)
REFERENCES Users(user_id)
ON DELETE CASCADE;


-- Xóa khóa ngoại cũ
ALTER TABLE Friends
DROP FOREIGN KEY friends_ibfk_1,
DROP FOREIGN KEY friends_ibfk_2;

-- Thêm lại với CASCADE
ALTER TABLE Friends
ADD CONSTRAINT fk_friends_user
FOREIGN KEY (user_id)
REFERENCES Users(user_id)
ON DELETE CASCADE,

ADD CONSTRAINT fk_friends_friend
FOREIGN KEY (friend_id)
REFERENCES Users(user_id)
ON DELETE CASCADE;

-- Xóa khóa ngoại cũ
ALTER TABLE Likes
DROP FOREIGN KEY likes_ibfk_1,
DROP FOREIGN KEY likes_ibfk_2;

-- Thêm lại với CASCADE
ALTER TABLE Likes
ADD CONSTRAINT fk_likes_users
FOREIGN KEY (user_id)
REFERENCES Users(user_id)
ON DELETE CASCADE,

ADD CONSTRAINT fk_likes_posts
FOREIGN KEY (post_id)
REFERENCES Posts(post_id)
ON DELETE CASCADE;






	 
    
	
 