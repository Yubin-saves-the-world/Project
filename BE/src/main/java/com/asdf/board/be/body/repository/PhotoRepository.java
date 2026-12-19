package com.asdf.board.be.body.repository;

import com.asdf.board.be.body.entity.Photo;
import com.asdf.board.be.global.persistence.BulkWrite;
import java.util.List;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface PhotoRepository extends JpaRepository<Photo, Long> {
    Page<Photo> findByUserIdAndDeletedAtIsNullOrderByCreatedAtDesc(Long userId, Pageable pageable);

    List<Photo> findByUserIdAndType(Long userId, Photo.Type type);

    @Query("select p.storageKey from Photo p")
    List<String> findStorageKeys();

    @BulkWrite
    @Query("delete from Photo p where p.id = :id")
    void deleteRow(@Param("id") Long id);
}
